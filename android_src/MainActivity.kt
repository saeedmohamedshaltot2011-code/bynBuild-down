package com.ytsaver.yt_saver

import android.Manifest
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer

class MainActivity : FlutterActivity() {
    private var pendingStorage: MethodChannel.Result? = null
    private var pendingNotif: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ytsaver/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ensureStorage" -> ensureStorage(result)
                    "ensureNotif" -> ensureNotif(result)
                    "notifShow" -> {
                        val t = call.argument<String>("title") ?: "YT Saver"
                        val p = call.argument<Int>("percent") ?: 0
                        notifShow(t, p)
                        result.success(true)
                    }
                    "notifStop" -> {
                        try {
                            stopService(Intent(this, DownloadService::class.java))
                        } catch (_: Throwable) {
                        }
                        result.success(true)
                    }
                    "mux" -> {
                        val v = call.argument<String>("video")!!
                        val a = call.argument<String>("audio")!!
                        val o = call.argument<String>("out")!!
                        bg(result) { mux(v, a, o); true }
                    }
                    "save" -> {
                        val p = call.argument<String>("path")!!
                        val n = call.argument<String>("name")!!
                        val m = call.argument<String>("mime")!!
                        bg(result) { saveToGallery(p, n, m) }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun bg(result: MethodChannel.Result, f: () -> Any?) {
        Thread {
            try {
                val r = f()
                runOnUiThread { result.success(r) }
            } catch (e: Throwable) {
                runOnUiThread { result.error("err", e.message, null) }
            }
        }.start()
    }

    private fun notifShow(title: String, pct: Int) {
        try {
            val s = DownloadService.inst
            if (s != null) {
                s.update(title, pct)
            } else {
                val i = Intent(this, DownloadService::class.java)
                    .putExtra("title", title)
                    .putExtra("percent", pct)
                ContextCompat.startForegroundService(this, i)
            }
        } catch (_: Throwable) {
        }
    }

    private fun ensureStorage(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= 29 ||
            ContextCompat.checkSelfPermission(this, Manifest.permission.WRITE_EXTERNAL_STORAGE)
            == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        pendingStorage = result
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 77)
    }

    private fun ensureNotif(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 ||
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
            == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        pendingNotif = result
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.POST_NOTIFICATIONS), 78)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val ok = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (requestCode == 77) {
            pendingStorage?.success(ok)
            pendingStorage = null
        } else if (requestCode == 78) {
            pendingNotif?.success(ok)
            pendingNotif = null
        }
    }

    private fun pick(e: MediaExtractor, prefix: String): Int {
        for (i in 0 until e.trackCount) {
            val mime = e.getTrackFormat(i).getString(MediaFormat.KEY_MIME) ?: ""
            if (mime.startsWith(prefix)) return i
        }
        throw IllegalStateException("track not found: $prefix")
    }

    private fun copyTrack(e: MediaExtractor, m: MediaMuxer, idx: Int) {
        val buf = ByteBuffer.allocate(4 * 1024 * 1024)
        val info = MediaCodec.BufferInfo()
        while (true) {
            buf.clear()
            val size = e.readSampleData(buf, 0)
            if (size < 0) break
            val flags = if (e.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0)
                MediaCodec.BUFFER_FLAG_KEY_FRAME else 0
            info.set(0, size, e.sampleTime, flags)
            m.writeSampleData(idx, buf, info)
            e.advance()
        }
    }

    private fun mux(video: String, audio: String, out: String) {
        File(out).delete()
        val ve = MediaExtractor()
        val ae = MediaExtractor()
        val muxer = MediaMuxer(out, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        try {
            ve.setDataSource(video)
            ae.setDataSource(audio)
            val vt = pick(ve, "video/")
            val at = pick(ae, "audio/")
            ve.selectTrack(vt)
            ae.selectTrack(at)
            val vi = muxer.addTrack(ve.getTrackFormat(vt))
            val ai = muxer.addTrack(ae.getTrackFormat(at))
            muxer.start()
            copyTrack(ve, muxer, vi)
            copyTrack(ae, muxer, ai)
            muxer.stop()
        } finally {
            try { muxer.release() } catch (_: Throwable) {}
            ve.release()
            ae.release()
        }
    }

    private fun saveToGallery(path: String, name: String, mime: String): String {
        val isAudio = mime.startsWith("audio")
        if (Build.VERSION.SDK_INT >= 29) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                put(MediaStore.MediaColumns.MIME_TYPE, mime)
                put(
                    MediaStore.MediaColumns.RELATIVE_PATH,
                    if (isAudio) "Music/YTSaver" else "Movies/YTSaver"
                )
            }
            val base = if (isAudio) MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            else MediaStore.Video.Media.EXTERNAL_CONTENT_URI
            val uri = contentResolver.insert(base, values)
                ?: throw IllegalStateException("insert failed")
            contentResolver.openOutputStream(uri)?.use { o ->
                File(path).inputStream().use { it.copyTo(o) }
            } ?: throw IllegalStateException("stream failed")
            return uri.toString()
        } else {
            val root = Environment.getExternalStoragePublicDirectory(
                if (isAudio) Environment.DIRECTORY_MUSIC else Environment.DIRECTORY_MOVIES
            )
            val dir = File(root, "YTSaver")
            dir.mkdirs()
            val f = File(dir, name)
            File(path).copyTo(f, true)
            MediaScannerConnection.scanFile(this, arrayOf(f.absolutePath), arrayOf(mime), null)
            return f.absolutePath
        }
    }
}
