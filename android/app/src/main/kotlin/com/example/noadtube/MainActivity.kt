package com.example.noadtube

import android.app.Activity
import android.app.PictureInPictureParams
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.util.Rational
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

private const val PICK_VIDEO = 41

class MainActivity : AudioServiceActivity() {
    private var channel: MethodChannel? = null
    private var pickResult: MethodChannel.Result? = null
    private var autoPip = false
    private val worker = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noadtube/system").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "enterPip" -> {
                        enterPip()
                        result.success(null)
                    }
                    "setAutoPip" -> {
                        setAutoPip(call.arguments as Boolean)
                        result.success(null)
                    }
                    "thumbnail" -> thumbnail(call.argument("source")!!, call.argument("out")!!, result)
                    "pickVideo" -> pickVideo(result)
                    else -> result.notImplemented()
                }
            }
        }
    }

    private val hasPip
        get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    private fun pipParams(): PictureInPictureParams {
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) builder.setAutoEnterEnabled(autoPip)
        return builder.build()
    }

    private fun enterPip() {
        if (hasPip && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) enterPictureInPictureMode(pipParams())
    }

    private fun setAutoPip(on: Boolean) {
        autoPip = on
        if (hasPip && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) setPictureInPictureParams(pipParams())
    }

    // Android 12 and later enter by themselves; older versions need this.
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (autoPip && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) enterPip()
    }

    override fun onPictureInPictureModeChanged(inPip: Boolean, config: Configuration) {
        super.onPictureInPictureModeChanged(inPip, config)
        channel?.invokeMethod("pip", inPip)
    }

    private fun thumbnail(source: String, out: String, result: MethodChannel.Result) {
        worker.execute {
            val ok = runCatching {
                val retriever = MediaMetadataRetriever()
                try {
                    if (source.startsWith("http")) retriever.setDataSource(source, emptyMap())
                    else retriever.setDataSource(source)
                    val frame = retriever.getFrameAtTime(3_000_000)!!
                    val width = minOf(frame.width, 640)
                    val scaled = Bitmap.createScaledBitmap(frame, width, frame.height * width / frame.width, true)
                    // Renamed into place so a half-written file is never read.
                    val temp = File("$out.tmp")
                    temp.outputStream().use { scaled.compress(Bitmap.CompressFormat.JPEG, 80, it) }
                    temp.renameTo(File(out))
                } finally {
                    retriever.release()
                }
            }.getOrDefault(false)
            runOnUiThread { result.success(ok) }
        }
    }

    private fun pickVideo(result: MethodChannel.Result) {
        if (pickResult != null) return result.success(null)
        pickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("video/*")
        startActivityForResult(intent, PICK_VIDEO)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_VIDEO) return super.onActivityResult(requestCode, resultCode, data)
        val result = pickResult ?: return
        pickResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) return result.success(null)
        worker.execute {
            val picked = runCatching { copy(uri) }.getOrNull()
            runOnUiThread { result.success(picked) }
        }
    }

    /// The app keeps its own copy, so the video survives the original moving.
    private fun copy(uri: Uri): Map<String, Any> {
        val displayName = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null } ?: "video.mp4"
        val dir = File(filesDir, "uploads").apply { mkdirs() }
        val file = File(dir, "${System.currentTimeMillis()}.${displayName.substringAfterLast('.', "mp4")}")
        contentResolver.openInputStream(uri)!!.use { input -> file.outputStream().use { input.copyTo(it) } }
        val retriever = MediaMetadataRetriever()
        val duration = try {
            retriever.setDataSource(file.path)
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toInt() ?: 0
        } finally {
            retriever.release()
        }
        return mapOf("path" to file.path, "name" to displayName.substringBeforeLast('.'), "durationMs" to duration)
    }
}
