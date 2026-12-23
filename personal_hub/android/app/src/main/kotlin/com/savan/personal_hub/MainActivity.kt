package com.savan.personal_hub

import android.app.Activity
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.savan.personal_hub/sound"
    private val pickSoundRequestCode = 9412

    private var pendingPickResult: MethodChannel.Result? = null
    private var previewPlayer: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickSound" -> {
                        val kind = call.argument<String>("kind") ?: "notification"
                        val currentUri = call.argument<String>("currentUri")
                        launchSoundPicker(kind, currentUri, result)
                    }
                    "getDefaultSound" -> {
                        val kind = call.argument<String>("kind") ?: "notification"
                        val defaultUri = RingtoneManager.getDefaultUri(ringtoneTypeFor(kind))
                        val title = safeTitleFor(defaultUri)
                        result.success(mapOf("uri" to defaultUri?.toString(), "title" to title))
                    }
                    "previewSound" -> {
                        val uriStr = call.argument<String>("uri")
                        val kind = call.argument<String>("kind") ?: "notification"
                        playPreview(uriStr, kind)
                        result.success(null)
                    }
                    "stopPreview" -> {
                        stopPreview()
                        result.success(null)
                    }
                    "cacheAlarmSound" -> {
                        val uriStr = call.argument<String>("uri")
                        val cacheKey = call.argument<String>("cacheKey") ?: "default"
                        val path = copyUriToLocalFile(uriStr, cacheKey)
                        result.success(path)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun ringtoneTypeFor(kind: String): Int = when (kind) {
        "alarm" -> RingtoneManager.TYPE_ALARM
        "ringtone" -> RingtoneManager.TYPE_RINGTONE
        else -> RingtoneManager.TYPE_NOTIFICATION
    }

    private fun audioUsageFor(kind: String): Int = when (kind) {
        "alarm" -> AudioAttributes.USAGE_ALARM
        "ringtone" -> AudioAttributes.USAGE_NOTIFICATION_RINGTONE
        else -> AudioAttributes.USAGE_NOTIFICATION
    }

    private fun launchSoundPicker(
        kind: String,
        currentUri: String?,
        result: MethodChannel.Result
    ) {
        if (pendingPickResult != null) {
            result.error("BUSY", "Sound picker is already open.", null)
            return
        }
        val type = ringtoneTypeFor(kind)
        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
            putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, type)
            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
            putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Choose sound")
            val existing = if (!currentUri.isNullOrBlank()) {
                Uri.parse(currentUri)
            } else {
                RingtoneManager.getDefaultUri(type)
            }
            putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, existing)
        }
        pendingPickResult = result
        @Suppress("DEPRECATION")
        startActivityForResult(intent, pickSoundRequestCode)
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickSoundRequestCode) return
        val callback = pendingPickResult ?: return
        pendingPickResult = null

        if (resultCode != Activity.RESULT_OK || data == null) {
            callback.success(null)
            return
        }

        val pickedUri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
        } else {
            data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        }
        if (pickedUri == null) {
            callback.success(null)
            return
        }
        val title = safeTitleFor(pickedUri)
        callback.success(mapOf("uri" to pickedUri.toString(), "title" to title))
    }

    private fun safeTitleFor(uri: Uri?): String {
        if (uri == null) return "System default"
        return try {
            val ringtone = RingtoneManager.getRingtone(this, uri)
            val title = ringtone?.getTitle(this)?.trim()
            if (title.isNullOrEmpty()) "System default" else title
        } catch (_: Exception) {
            "System default"
        }
    }

    private fun playPreview(uriStr: String?, kind: String) {
        stopPreview()
        val type = ringtoneTypeFor(kind)
        val targetUri = if (!uriStr.isNullOrBlank()) {
            Uri.parse(uriStr)
        } else {
            RingtoneManager.getDefaultUri(type)
        } ?: return

        try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(audioUsageFor(kind))
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(this@MainActivity, targetUri)
                setOnCompletionListener { stopPreview() }
                prepare()
                start()
            }
            previewPlayer = player
        } catch (_: Exception) {
            // Fallback to default URI if saved URI is missing or unavailable.
            val fallbackUri = RingtoneManager.getDefaultUri(type) ?: return
            try {
                val player = MediaPlayer().apply {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(audioUsageFor(kind))
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    setDataSource(this@MainActivity, fallbackUri)
                    setOnCompletionListener { stopPreview() }
                    prepare()
                    start()
                }
                previewPlayer = player
            } catch (_: Exception) {
                stopPreview()
            }
        }
    }

    private fun stopPreview() {
        previewPlayer?.let { p ->
            try {
                if (p.isPlaying) p.stop()
                p.reset()
                p.release()
            } catch (_: Exception) {}
        }
        previewPlayer = null
    }

    private fun copyUriToLocalFile(uriStr: String?, cacheKey: String): String? {
        if (uriStr.isNullOrBlank()) return null
        return try {
            val uri = Uri.parse(uriStr)
            val dir = File(filesDir, "alarm_sounds")
            if (!dir.exists()) dir.mkdirs()
            val safeKey = cacheKey.replace(Regex("[^a-zA-Z0-9_-]"), "_")
            val dest = File(dir, "$safeKey.audio")
            contentResolver.openInputStream(uri)?.use { input ->
                dest.outputStream().use { output ->
                    input.copyTo(output)
                }
            } ?: return null
            if (dest.length() > 0) dest.absolutePath else null
        } catch (_: Exception) {
            null
        }
    }

    override fun onDestroy() {
        stopPreview()
        super.onDestroy()
    }
}
