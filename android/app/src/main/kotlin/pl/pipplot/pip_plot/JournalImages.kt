// Reads bounded images from the Android camera and system document picker.
package pl.pipplot.pip_plot

import android.content.ContentResolver
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import java.io.ByteArrayOutputStream

object JournalImages {
    private const val maxSide = 1280
    private const val maxBytes = 768 * 1024

    fun read(resolver: ContentResolver, uri: Uri): ByteArray {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        resolver.openInputStream(uri)!!.use { BitmapFactory.decodeStream(it, null, bounds) }
        require(bounds.outWidth > 0 && bounds.outHeight > 0)
        val largest = maxOf(bounds.outWidth, bounds.outHeight)
        var sample = 1
        while (largest / sample > maxSide * 2) sample *= 2
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val bitmap = resolver.openInputStream(uri)!!.use {
            requireNotNull(BitmapFactory.decodeStream(it, null, options))
        }
        val orientation = runCatching {
            resolver.openInputStream(uri)!!.use {
                ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1)
            }
        }.getOrDefault(1)
        val ratio = minOf(1f, maxSide.toFloat() / maxOf(bitmap.width, bitmap.height))
        val matrix = Matrix().apply {
            postScale(ratio, ratio)
            when (orientation) {
                2 -> postScale(-1f, 1f)
                3 -> postRotate(180f)
                4 -> postScale(1f, -1f)
                5 -> { postRotate(90f); postScale(-1f, 1f) }
                6 -> postRotate(90f)
                7 -> { postRotate(270f); postScale(-1f, 1f) }
                8 -> postRotate(270f)
            }
        }
        val photo = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        try {
            for (quality in listOf(84, 70, 56, 42)) {
                val bytes = ByteArrayOutputStream()
                check(photo.compress(Bitmap.CompressFormat.JPEG, quality, bytes))
                if (bytes.size() <= maxBytes) return bytes.toByteArray()
            }
            error("Photo exceeds size limit")
        } finally {
            if (photo !== bitmap) photo.recycle()
            bitmap.recycle()
        }
    }
}
