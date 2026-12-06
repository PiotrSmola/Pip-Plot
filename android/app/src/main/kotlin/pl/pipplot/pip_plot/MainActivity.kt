// Bridges the system backup and photo pickers and task notifications to Flutter.
package pl.pipplot.pip_plot

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.ClipData
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import androidx.core.content.FileProvider
import java.io.File
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var export: ByteArray? = null
    private var photoResult: MethodChannel.Result? = null
    private var notificationResult: MethodChannel.Result? = null
    private var cameraFile: File? = null
    private val request = 4052
    private val photoRequest = 4053
    private val notificationRequest = 4054
    private val maxBytes = 32 * 1024 * 1024

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "pl.pipplot/garden").setMethodCallHandler { call, result ->
            when (call.method) {
                "reminders" -> try {
                    GardenReminders.replace(
                        this, call.argument<List<*>>("tasks") ?: emptyList<Any>(),
                        call.argument<String>("channel") ?: "Pip & Plot"
                    )
                    result.success(null)
                } catch (e: Exception) {
                    result.error("reminders", e.localizedMessage, null)
                }
                "reminderLaunch" -> {
                    val id = intent.getIntExtra(GardenReminders.launch, 0)
                    intent.removeExtra(GardenReminders.launch)
                    result.success(id.takeIf { it > 0 })
                }
                "notificationPermission" -> askForNotifications(result)
                "photo", "camera" -> pickPhoto(call.method == "camera", result)
                else -> result.notImplemented()
            }
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, "pl.pipplot/backup").setMethodCallHandler { call, result ->
            if (pending != null || photoResult != null) {
                result.error("busy", null, null)
                return@setMethodCallHandler
            }
            val intent = when (call.method) {
                "save" -> {
                    export = call.argument<String>("content")?.toByteArray(Charsets.UTF_8)
                    if (export == null || export!!.size > maxBytes) {
                        export = null
                        result.error("size", null, null)
                        return@setMethodCallHandler
                    }
                    Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        type = "application/json"
                        putExtra(Intent.EXTRA_TITLE, "pip-plot-backup.json")
                    }
                }
                "open" -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply { type = "*/*" }
                else -> { result.notImplemented(); return@setMethodCallHandler }
            }
            pending = result
            try {
                startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), request)
            } catch (e: Exception) {
                pending = null
                export = null
                result.error("picker", e.localizedMessage, null)
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    private fun askForNotifications(result: MethodChannel.Result) {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT < 33 ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(manager.areNotificationsEnabled())
        } else if (notificationResult == null) {
            notificationResult = result
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), notificationRequest)
        } else {
            result.success(false)
        }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code != notificationRequest) return
        val result = notificationResult
        notificationResult = null
        result?.success(results.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }

    private fun cameraUri(file: File): Uri =
        FileProvider.getUriForFile(this, "$packageName.journal", file)

    private fun pickPhoto(camera: Boolean, result: MethodChannel.Result) {
        if (photoResult != null || pending != null) {
            result.error("busy", null, null)
            return
        }
        try {
            val intent = if (camera) {
                val directory = File(cacheDir, "journal_camera").apply { mkdirs() }
                directory.listFiles()?.forEach { it.delete() }
                val file = File.createTempFile("photo-", ".jpg", directory)
                cameraFile = file
                val uri = cameraUri(file)
                Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                    putExtra(MediaStore.EXTRA_OUTPUT, uri)
                    clipData = ClipData.newRawUri("Garden photo", uri)
                    addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
            } else {
                Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    type = "image/*"
                    addCategory(Intent.CATEGORY_OPENABLE)
                }
            }
            photoResult = result
            startActivityForResult(intent, photoRequest)
        } catch (e: Exception) {
            cameraFile?.delete()
            cameraFile = null
            photoResult = null
            result.error("photo", e.localizedMessage, null)
        }
    }

    private fun finishPhoto(resultCode: Int, data: Intent?) {
        val result = photoResult ?: return
        val file = cameraFile
        cameraFile = null
        val uri = if (file != null) cameraUri(file) else data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            file?.delete()
            photoResult = null
            result.success(null)
            return
        }
        Thread {
            val decoded = runCatching { JournalImages.read(contentResolver, uri) }
            file?.delete()
            runOnUiThread {
                photoResult = null
                decoded.fold(
                    onSuccess = { result.success(it) },
                    onFailure = { result.error("photo", it.localizedMessage, null) }
                )
            }
        }.start()
    }

    @Deprecated("System document picker result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == photoRequest) {
            finishPhoto(resultCode, data)
            return
        }
        if (requestCode != request) return
        val result = pending ?: return
        val bytes = export
        export = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending = null
            result.success(null)
            return
        }
        Thread {
            try {
                val value: Any = if (bytes != null) {
                    requireNotNull(contentResolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                    true
                } else {
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        val buffer = ByteArray(8192)
                        val output = ByteArrayOutputStream()
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            require(output.size() + count <= maxBytes)
                            output.write(buffer, 0, count)
                        }
                        Charsets.UTF_8.newDecoder().decode(java.nio.ByteBuffer.wrap(output.toByteArray())).toString()
                    }
                }
                runOnUiThread { pending = null; result.success(value) }
            } catch (e: Exception) {
                runOnUiThread { pending = null; result.error("file", e.localizedMessage, null) }
            }
        }.start()
    }
}
