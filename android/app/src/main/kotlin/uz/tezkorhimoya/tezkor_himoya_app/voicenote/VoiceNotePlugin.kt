package uz.tezkorhimoya.tezkor_himoya_app.voicenote

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaDataSource
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.File
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min

/**
 * Ovozli xabar — kanal `tezkor/voice_note` (Dart: `lib/core/voice_note/voice_note_platform.dart`).
 *
 * - Yozish: `MediaRecorder`, AAC / MPEG_4 (`.m4a`), 44,1 kHz mono, 64 kbit/s; pauza va davom
 *   (API 24+); ovoz balandligi `maxAmplitude` dan (0..1, iOS bilan bir xil shkala).
 *   RECORD_AUDIO ish vaqtida so'raladi (manifestda bor). Qo'ng'iroq ketayotganda (WebRTC —
 *   `MODE_IN_COMMUNICATION`) yozilmaydi — `in_call`.
 * - Tinglash: bitta `MediaPlayer`, ovoz baytlari xotiradan (`MediaDataSource`, diskka yozilmaydi),
 *   tezlik 1–2× (`PlaybackParams`), vaqtinchalik audio fokus (qo'ng'iroq paytida — so'ralmaydi).
 * - `openSettings` — ilovaning tizim sozlamalari (ruxsatni yoqish uchun).
 *
 * Xatolar (kod): `permission_denied`, `in_call`, `busy`, `failed`. Hech narsa log qilinmaydi.
 *
 * Ro'yxatdan o'tkazish — `MainActivity.configureFlutterEngine`:
 * `flutterEngine.plugins.add(VoiceNotePlugin())`.
 */
class VoiceNotePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener {
    private var channel: MethodChannel? = null
    private var appContext: Context? = null
    private var binding: ActivityPluginBinding? = null
    private var pendingPermission: MethodChannel.Result? = null

    private var recorder: MediaRecorder? = null
    private var recordPath: String? = null

    /** Tugagan bo'laklar (ms) va joriy bo'lak boshi (0 — yozilmayapti). */
    private var recorded = 0L
    private var segmentStart = 0L

    private var player: MediaPlayer? = null
    private var completed = false
    private var rate = 1f
    private var focus: AudioFocusRequest? = null
    private var legacyFocus = false

    override fun onAttachedToEngine(b: FlutterPlugin.FlutterPluginBinding) {
        appContext = b.applicationContext
        channel = MethodChannel(b.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(b: FlutterPlugin.FlutterPluginBinding) {
        cancelRecording()
        releasePlayer()
        channel?.setMethodCallHandler(null)
        channel = null
        appContext = null
    }

    override fun onAttachedToActivity(b: ActivityPluginBinding) {
        binding = b
        b.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = detach()

    override fun onReattachedToActivityForConfigChanges(b: ActivityPluginBinding) = onAttachedToActivity(b)

    override fun onDetachedFromActivity() {
        detach()
        pendingPermission?.success("denied")
        pendingPermission = null
    }

    private fun detach() {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "micPermission" -> result.success(if (granted()) "granted" else "undetermined")
            "requestMicPermission" -> requestPermission(result)
            "startRecording" -> start(call.argument<String>("path"), result)
            "pauseRecording" -> {
                pauseRecording()
                result.success(null)
            }
            "resumeRecording" -> resumeRecording(result)
            "recordingStatus" -> result.success(recordingStatus())
            "stopRecording" -> result.success(stopRecording())
            "cancelRecording" -> {
                cancelRecording()
                result.success(null)
            }
            "probe" -> result.success(probe(call.argument<ByteArray>("bytes")))
            "load" -> load(call.argument<ByteArray>("bytes"), result)
            "play" -> play(
                call.argument<Number>("rate")?.toFloat() ?: 1f,
                call.argument<Boolean>("keepSession") ?: false,
                result,
            )
            "pause" -> {
                try {
                    player?.takeIf { it.isPlaying }?.pause()
                } catch (e: IllegalStateException) {
                    // Pleer allaqachon to'xtagan.
                }
                abandonFocus()
                result.success(null)
            }
            "seek" -> {
                val ms = call.argument<Number>("ms")?.toInt() ?: 0
                try {
                    player?.seekTo(max(0, ms))
                    completed = false
                } catch (e: IllegalStateException) {
                    // Keyingi o'lchov haqiqiy joyni ko'rsatadi.
                }
                result.success(null)
            }
            "setRate" -> {
                rate = (call.argument<Number>("rate")?.toFloat() ?: 1f).coerceIn(0.5f, 2f)
                player?.takeIf { it.isPlaying }?.let { applyRate(it) }
                result.success(null)
            }
            "playStatus" -> result.success(playStatus())
            "release" -> {
                releasePlayer()
                result.success(null)
            }
            "openSettings" -> result.success(openSettings())
            else -> result.notImplemented()
        }
    }

    // ── Ruxsat ──────────────────────────────────────────────────────

    private fun granted(): Boolean {
        val ctx = appContext ?: return false
        return ctx.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestPermission(result: MethodChannel.Result) {
        if (granted()) return result.success("granted")
        val activity = binding?.activity ?: return result.success("denied")
        if (pendingPermission != null) return result.error("busy", null, null)
        pendingPermission = result
        activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST_MIC)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_MIC) return false
        val result = pendingPermission ?: return true
        pendingPermission = null
        val ok = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        result.success(if (ok) "granted" else "denied")
        return true
    }

    // ── Yozish ──────────────────────────────────────────────────────

    private fun audioManager(): AudioManager? = appContext?.getSystemService(Context.AUDIO_SERVICE) as? AudioManager

    /** Qo'ng'iroq ovozi ishlayapti (WebRTC yoki GSM). */
    private fun callAudioActive(): Boolean {
        val mode = audioManager()?.mode ?: return false
        return mode == AudioManager.MODE_IN_COMMUNICATION || mode == AudioManager.MODE_IN_CALL
    }

    private fun start(path: String?, result: MethodChannel.Result) {
        val ctx = appContext ?: return result.error("failed", null, null)
        if (path.isNullOrEmpty()) return result.error("failed", null, null)
        if (recorder != null) return result.error("busy", null, null)
        if (!granted()) return result.error("permission_denied", null, null)
        if (callAudioActive()) return result.error("in_call", null, null)
        releasePlayer()
        val file = File(path)
        file.parentFile?.mkdirs()
        val rec = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) MediaRecorder(ctx) else @Suppress("DEPRECATION") MediaRecorder()
        try {
            rec.setAudioSource(MediaRecorder.AudioSource.MIC)
            rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            rec.setAudioSamplingRate(44_100)
            rec.setAudioChannels(1)
            rec.setAudioEncodingBitRate(64_000)
            rec.setOutputFile(path)
            rec.prepare()
            rec.start()
        } catch (e: Exception) {
            rec.release()
            file.delete()
            return result.error("failed", null, null)
        }
        requestFocus(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE)
        recorder = rec
        recordPath = path
        recorded = 0L
        segmentStart = SystemClock.elapsedRealtime()
        result.success(null)
    }

    private fun closeSegment() {
        if (segmentStart > 0) {
            recorded += SystemClock.elapsedRealtime() - segmentStart
            segmentStart = 0L
        }
    }

    private fun elapsed(): Long = recorded + if (segmentStart > 0) SystemClock.elapsedRealtime() - segmentStart else 0L

    private fun pauseRecording() {
        val rec = recorder ?: return
        if (segmentStart == 0L) return
        try {
            rec.pause()
        } catch (e: IllegalStateException) {
            return
        }
        closeSegment()
    }

    private fun resumeRecording(result: MethodChannel.Result) {
        val rec = recorder ?: return result.error("failed", null, null)
        if (segmentStart > 0) return result.success(null)
        if (callAudioActive()) return result.error("in_call", null, null)
        try {
            rec.resume()
        } catch (e: IllegalStateException) {
            return result.error("failed", null, null)
        }
        segmentStart = SystemClock.elapsedRealtime()
        result.success(null)
    }

    private fun recordingStatus(): Map<String, Any> {
        val rec = recorder ?: return mapOf("elapsedMs" to 0, "level" to 0.0, "recording" to false)
        val recording = segmentStart > 0
        var level = 0.0
        if (recording) {
            val amp = try {
                rec.maxAmplitude
            } catch (e: IllegalStateException) {
                0
            }
            if (amp > 0) {
                // −50 dB … 0 dB → 0 … 1 (iOS `averagePower` bilan bir xil shkala).
                val db = 20 * log10(amp / 32767.0)
                level = min(1.0, max(0.0, (db + 50) / 50))
            }
        }
        return mapOf("elapsedMs" to elapsed(), "level" to level, "recording" to recording)
    }

    private fun stopRecording(): Map<String, Any>? {
        val rec = recorder ?: return null
        val path = recordPath ?: return null
        closeSegment()
        val measured = recorded
        recorder = null
        recordPath = null
        abandonFocus()
        val file = File(path)
        try {
            rec.stop()
        } catch (e: RuntimeException) {
            // Hech narsa yozilmagan (juda qisqa) — fayl yaroqsiz.
            rec.release()
            file.delete()
            return null
        }
        rec.release()
        if (!file.exists() || file.length() <= 0) {
            file.delete()
            return null
        }
        val duration = durationOf(path) ?: measured
        return mapOf("path" to path, "durationMs" to (if (duration > 0) duration else measured))
    }

    private fun cancelRecording() {
        val rec = recorder ?: return
        val path = recordPath
        recorder = null
        recordPath = null
        segmentStart = 0L
        recorded = 0L
        try {
            rec.stop()
        } catch (e: RuntimeException) {
            // Yozuv bo'sh edi.
        }
        rec.release()
        abandonFocus()
        if (path != null) File(path).delete()
    }

    private fun durationOf(path: String): Long? {
        val r = MediaMetadataRetriever()
        return try {
            r.setDataSource(path)
            r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
        } catch (e: Exception) {
            null
        } finally {
            try {
                r.release()
            } catch (e: Exception) {
                // Bo'shatishda xato muhim emas.
            }
        }
    }

    // ── Tinglash ────────────────────────────────────────────────────

    /** Xotiradagi ovoz (diskka yozilmaydi). */
    private class BytesSource(private val data: ByteArray) : MediaDataSource() {
        override fun readAt(position: Long, buffer: ByteArray, offset: Int, size: Int): Int {
            if (position >= data.size) return -1
            val n = min(size.toLong(), data.size - position).toInt()
            System.arraycopy(data, position.toInt(), buffer, offset, n)
            return n
        }

        override fun getSize(): Long = data.size.toLong()

        override fun close() {}
    }

    private fun probe(bytes: ByteArray?): Int? {
        if (bytes == null || bytes.isEmpty()) return null
        val r = MediaMetadataRetriever()
        return try {
            r.setDataSource(BytesSource(bytes))
            r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toIntOrNull()?.takeIf { it > 0 }
        } catch (e: Exception) {
            null
        } finally {
            try {
                r.release()
            } catch (e: Exception) {
                // Bo'shatishda xato muhim emas.
            }
        }
    }

    private fun load(bytes: ByteArray?, result: MethodChannel.Result) {
        releasePlayer()
        if (bytes == null || bytes.isEmpty()) return result.error("failed", null, null)
        val mp = MediaPlayer()
        try {
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build(),
            )
            mp.setDataSource(BytesSource(bytes))
            mp.prepare()
        } catch (e: Exception) {
            mp.release()
            return result.error("failed", null, null)
        }
        mp.setOnCompletionListener {
            completed = true
            abandonFocus()
        }
        mp.setOnErrorListener { _, _, _ ->
            completed = false
            abandonFocus()
            true
        }
        player = mp
        completed = false
        result.success(mp.duration)
    }

    private fun applyRate(mp: MediaPlayer) {
        try {
            // Diqqat: `playbackParams` o'rnatilishi ijroni boshlaydi — faqat o'ynayotganda/boshlashda.
            mp.playbackParams = mp.playbackParams.setSpeed(rate)
        } catch (e: Exception) {
            // Tezlik qurilmada qo'llab-quvvatlanmaydi — oddiy tezlikda.
        }
    }

    private fun play(newRate: Float, keepSession: Boolean, result: MethodChannel.Result) {
        val mp = player ?: return result.error("failed", null, null)
        rate = newRate.coerceIn(0.5f, 2f)
        if (!keepSession && recorder == null && !callAudioActive()) requestFocus(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        completed = false
        try {
            applyRate(mp)
            if (!mp.isPlaying) mp.start()
        } catch (e: IllegalStateException) {
            return result.error("failed", null, null)
        }
        result.success(null)
    }

    private fun playStatus(): Map<String, Any>? {
        val mp = player ?: return null
        return try {
            mapOf(
                "positionMs" to (if (completed) 0 else mp.currentPosition),
                "durationMs" to mp.duration,
                "playing" to mp.isPlaying,
                "completed" to completed,
            )
        } catch (e: IllegalStateException) {
            null
        }
    }

    private fun releasePlayer() {
        val mp = player ?: return
        player = null
        completed = false
        try {
            mp.stop()
        } catch (e: IllegalStateException) {
            // Hali tayyorlanmagan yoki to'xtagan.
        }
        mp.release()
        abandonFocus()
    }

    // ── Audio fokus ─────────────────────────────────────────────────

    private fun requestFocus(kind: Int) {
        val am = audioManager() ?: return
        abandonFocus()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = AudioFocusRequest.Builder(kind)
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build(),
                )
                .build()
            am.requestAudioFocus(request)
            focus = request
        } else {
            @Suppress("DEPRECATION")
            am.requestAudioFocus(null, AudioManager.STREAM_MUSIC, kind)
            legacyFocus = true
        }
    }

    private fun abandonFocus() {
        val am = audioManager()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = focus ?: return
            focus = null
            am?.abandonAudioFocusRequest(request)
        } else if (legacyFocus) {
            legacyFocus = false
            @Suppress("DEPRECATION")
            am?.abandonAudioFocus(null)
        }
    }

    private fun openSettings(): Boolean {
        val ctx = binding?.activity ?: appContext ?: return false
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", ctx.packageName, null))
            if (binding?.activity == null) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private companion object {
        const val CHANNEL = "tezkor/voice_note"

        /** RECORD_AUDIO so'rovi (boshqa plaginlar: 4211, 4212 — CallDevicePlugin). */
        const val REQUEST_MIC = 4221
    }
}
