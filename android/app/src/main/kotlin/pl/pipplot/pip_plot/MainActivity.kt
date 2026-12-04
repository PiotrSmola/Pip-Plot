package pl.pipplot.pip_plot

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var export: ByteArray? = null
    private val request = 4052
    private val maxBytes = 32 * 1024 * 1024

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "pl.pipplot/backup").setMethodCallHandler { call, result ->
            if (pending != null) {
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

    @Deprecated("System document picker result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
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
