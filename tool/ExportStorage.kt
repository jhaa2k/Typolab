package com.jhaa2k.typolab

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.plugin.common.MethodChannel
import java.io.File

class ExportStorage(private val activity: Activity) {
    private data class Pending(val file: File, val result: MethodChannel.Result, val name: String)
    private var pending: Pending? = null
    private val requestCode = 7012

    fun save(path: String?, name: String?, extension: String?, result: MethodChannel.Result) {
        val ext = extension?.lowercase()
        val mime = when (ext) {
            "png" -> "image/png"
            "jpg", "jpeg" -> "image/jpeg"
            "webp" -> "image/webp"
            "pdf" -> "application/pdf"
            "svg" -> "image/svg+xml"
            "tlp" -> "application/octet-stream"
            else -> null
        }
        if (path == null || name.isNullOrBlank() || mime == null || name.contains('/') || name.contains('\\')) {
            result.error("INVALID_EXPORT", "Invalid export file", null); return
        }
        val file = try { File(path).canonicalFile } catch (e: Exception) {
            result.error("INVALID_EXPORT", e.message, null); return
        }
        if (!file.path.startsWith(activity.cacheDir.canonicalPath + File.separator) || !file.isFile || file.length() <= 0L) {
            result.error("INVALID_EXPORT", "Missing or invalid cache file", null); return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            Thread {
                var uri: Uri? = null
                val resolver = activity.contentResolver
                try {
                    val image = ext == "png" || ext == "jpg" || ext == "jpeg" || ext == "webp"
                    val folder = (if (image) Environment.DIRECTORY_PICTURES else Environment.DIRECTORY_DOWNLOADS) + "/TypoLab"
                    val collection = if (image) MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY) else MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                    val values = ContentValues().apply {
                        put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                        put(MediaStore.MediaColumns.MIME_TYPE, mime)
                        put(MediaStore.MediaColumns.RELATIVE_PATH, folder)
                        put(MediaStore.MediaColumns.IS_PENDING, 1)
                    }
                    val item = resolver.insert(collection, values) ?: throw IllegalStateException("Could not create storage entry")
                    uri = item
                    resolver.openOutputStream(item, "w")?.use { output ->
                        val written = file.inputStream().use { input -> input.copyTo(output) }
                        if (written != file.length()) throw IllegalStateException("Incomplete export write")
                        output.flush()
                    } ?: throw IllegalStateException("Could not open storage file")
                    val completed = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
                    if (resolver.update(item, completed, null, null) <= 0) throw IllegalStateException("Could not finalize storage file")
                    val actualName = try { resolver.query(item, arrayOf(MediaStore.MediaColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                        if (cursor.moveToFirst()) cursor.getString(0) else name
                    } ?: name } catch (_: Exception) { name }
                    activity.runOnUiThread { result.success("$folder/$actualName") }
                } catch (e: Exception) {
                    uri?.let { try { resolver.delete(it, null, null) } catch (_: Exception) {} }
                    activity.runOnUiThread { result.error("SAVE_FAILED", e.message, null) }
                }
            }.start()
        } else {
            if (pending != null) { result.error("BUSY", "Another export is pending", null); return }
            pending = Pending(file, result, name)
            try {
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = mime
                    putExtra(Intent.EXTRA_TITLE, name)
                }
                activity.startActivityForResult(intent, requestCode)
            } catch (e: Exception) {
                pending = null; result.error("SAVE_FAILED", e.message, null)
            }
        }
    }

    fun onActivityResult(code: Int, resultCode: Int, data: Intent?): Boolean {
        if (code != requestCode) return false
        val request = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) { request.result.success(null); return true }
        Thread {
            try {
                activity.contentResolver.openOutputStream(uri, "w")?.use { output ->
                    val written = request.file.inputStream().use { input -> input.copyTo(output) }
                    if (written != request.file.length()) throw IllegalStateException("Incomplete export write")
                    output.flush()
                } ?: throw IllegalStateException("Could not write document")
                activity.runOnUiThread { request.result.success(request.name) }
            } catch (e: Exception) {
                activity.runOnUiThread { request.result.error("SAVE_FAILED", e.message, null) }
            }
        }.start()
        return true
    }
}
