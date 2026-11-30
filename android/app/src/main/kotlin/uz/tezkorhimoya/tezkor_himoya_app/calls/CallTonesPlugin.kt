package uz.tezkorhimoya.tezkor_himoya_app.calls

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import uz.tezkorhimoya.tezkor_himoya_app.R

/**
 * Qo'ng'iroq ohanglari va tebranish — kanal `tezkor/call_tones` (Dart:
 * `lib/core/platform/call_tones.dart`, iOS: `ios/Runner/CallTonesBridge.swift`).
 *
 * Dart → Android. Javob doim bool (true — bajarildi; jim rejim tufayli ovozsiz bo'lsa ham);
 * xato ham false, istisno qaytmaydi:
 * - `ringtone {on}` — kiruvchi qo'ng'iroq jiringlashi ([CallRinger]): telefonning o'z
 *   qo'ng'iroq ohangi (`Settings.System.DEFAULT_RINGTONE_URI` — egasi qarori 2026-11-21),
 *   `USAGE_NOTIFICATION_RINGTONE` — qo'ng'iroq ovozi balandligida. Jim yoki tebranish rejimida,
 *   "Bezovta qilmang" qo'ng'iroqlarni o'tkazmasa, ohang "Yo'q" bo'lsa yoki boshqa qo'ng'iroq
 *   davom etayotgan bo'lsa — ovozsiz (tizim dialeri kabi). Jiringlash davomida boshqa ilova
 *   musiqasi to'xtaydi (ovoz fokusi). Takrorlanadi; 75 s da o'zi to'xtaydi (Dart to'xtatmasa — zaxira).
 *   Kiruvchi qo'ng'iroq bildirishnomasi ([IncomingCallNotifier]) o'zi jiringlab turganda
 *   ilova ichidagi ohang yangramaydi (ikki ohang ustma-ust chiqmasin); u yopilsa — davom etadi.
 * - `ringback {on}` — chaqiruvchiga gudok (`res/raw/call_ringback.wav`: 425 Hz, 1,1 s / 2,4 s)
 *   qo'ng'iroq ovozi yo'lida (`USAGE_VOICE_COMMUNICATION`: quloq karnayi, karnay yoki quloqchin —
 *   qo'ng'iroq qayerda bo'lsa), takrorlanadi; 75 s zaxira chegarasi.
 * - `tone {kind: join|leave|end|newOrder|warning}` — qisqa ohang (`res/raw/call_*.wav`).
 *   Qo'ng'iroq paytida (`MODE_IN_COMMUNICATION`) — qo'ng'iroq yo'lida; aks holda bildirishnoma
 *   ovozi (`USAGE_NOTIFICATION_EVENT`): jim/tebranish rejimida chalinmaydi, "Bezovta qilmang"ga
 *   bo'ysunadi. Bir vaqtda ko'pi bilan 3 ta.
 * - `vibrate {pattern: ring|alert|stop}` — `ring`: 1 s tebranish / 1 s tanaffus, takrorlanadi
 *   (`USAGE_RINGTONE`: tizimning "qo'ng'iroqda tebranish" sozlamasi va jim rejim hisobga
 *   olinadi; 75 s zaxira); `alert`: qisqa ikki marta (bildirishnoma tebranishi); `stop`.
 * - `stopAll` — hammasi to'xtaydi; kiruvchi qo'ng'iroq bildirishnomasi ham yopiladi (uning
 *   ohangi ham "barcha ovoz"ning bir qismi).
 *
 * Ohanglar `tool/call_tones.dart` bilan yasaladi. Hech narsa log qilinmaydi.
 */
class CallTonesPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        CallRinger.attach(binding.applicationContext)
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        // Dart (jiringlash mantig'i) yo'q — ovoz va tebranish qolib ketmasin.
        context?.let { CallSounds.stopAll(it) }
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = context
        val answer: Boolean? = try {
            when (call.method) {
                "ringtone" -> ctx != null && CallRinger.ring(ctx, call.argument<Any>("on") == true)
                "ringback" -> ctx != null && CallSounds.ringback(ctx, call.argument<Any>("on") == true)
                "tone" -> ctx != null && CallSounds.tone(ctx, call.argument<Any>("kind") as? String)
                "vibrate" -> ctx != null && CallRinger.vibrate(ctx, call.argument<Any>("pattern") as? String)
                "stopAll" -> {
                    if (ctx != null) CallSounds.stopAll(ctx)
                    ctx != null
                }
                else -> null
            }
        } catch (e: Exception) {
            // Xato matni (qurilma ma'lumoti) qaytarilmaydi.
            false
        }
        if (answer == null) result.notImplemented() else result.success(answer)
    }

    private companion object {
        const val CHANNEL = "tezkor/call_tones"
    }
}

/**
 * Kiruvchi qo'ng'iroq jiringlashi: telefonning qo'ng'iroq ohangi va tebranishi (faqat asosiy
 * oqimda). Dart istagi ([ring], [vibrate]) va bildirishnoma holati ([IncomingCallNotifier.isAlerting])
 * bo'yicha [refresh] haqiqiy ovozni yoqadi yoki o'chiradi.
 */
internal object CallRinger {
    /** Dart to'xtatmasa — shuncha vaqtdan keyin o'zi to'xtaydi (jiringlash 60 s). */
    private const val CAP_MS = 75_000L

    /** Android 8.1 va pastida takrorlash tekshiruvi (`Ringtone.setLooping` — 9+). */
    private const val REPLAY_CHECK_MS = 500L

    /** 1 s tebranish, 1 s tanaffus (tizim dialeridagidek), 1-indeksdan takrorlanadi. */
    val RING_PATTERN = longArrayOf(0, 1000, 1000)

    /** Ikki qisqa tebranish (yangi buyurtma va h.k.). */
    private val ALERT_PATTERN = longArrayOf(0, 220, 140, 220)

    /** Qo'ng'iroq ohangi: qo'ng'iroq ovozi balandligi, jim rejim va "Bezovta qilmang"ga bo'ysunadi. */
    val RING_AUDIO: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    private val NOTIFY_AUDIO: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    private val handler = Handler(Looper.getMainLooper())
    private var context: Context? = null

    /** Dart istaklari. */
    private var wantSound = false
    private var wantVibration = false

    /** Bildirishnomada "Rad etish"/"Qabul qilish" bosildi yoki u surib tashlandi — shu jiringlash ovozsiz. */
    private var silenced = false

    /** Ovoz fokusini boshqasi oldi (masalan, GSM qo'ng'iroq) — qaytguncha ovozsiz. */
    private var focusLost = false
    private var focusHeld = false
    private var focusRequest: AudioFocusRequest? = null

    private var ringtone: Ringtone? = null
    private var vibrating = false

    /** Jiringlash paytida jim/tebranish rejimi yoki "Bezovta qilmang" o'zgarsa — darhol qo'llanadi. */
    private var modeReceiver: BroadcastReceiver? = null

    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        focusLost = change == AudioManager.AUDIOFOCUS_LOSS ||
            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT ||
            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK
        if (change == AudioManager.AUDIOFOCUS_LOSS) focusHeld = false
        refresh()
    }

    private val soundCap = Runnable {
        wantSound = false
        refresh()
    }

    private val vibrationCap = Runnable {
        wantVibration = false
        refresh()
    }

    private val replay = object : Runnable {
        override fun run() {
            val tone = ringtone ?: return
            try {
                if (!tone.isPlaying) tone.play()
            } catch (e: Exception) {
                // Ijro etib bo'lmadi — keyingi tekshiruvda yana.
            }
            handler.postDelayed(this, REPLAY_CHECK_MS)
        }
    }

    /** Jiringlash davom etmoqda (ovozsiz bo'lsa ham) — ekran qulfi ustida ko'rsatish shunga bog'liq. */
    val active: Boolean get() = wantSound || wantVibration

    fun attach(context: Context) {
        this.context = context.applicationContext
    }

    fun ring(context: Context, on: Boolean): Boolean {
        this.context = context.applicationContext
        handler.removeCallbacks(soundCap)
        wantSound = on
        if (on) {
            // Yangi jiringlash: oldingi "ovozsiz" holati tugadi.
            silenced = false
            handler.postDelayed(soundCap, CAP_MS)
        }
        refresh()
        return true
    }

    fun vibrate(context: Context, pattern: String?): Boolean {
        this.context = context.applicationContext
        return when (pattern) {
            "ring" -> {
                handler.removeCallbacks(vibrationCap)
                wantVibration = true
                handler.postDelayed(vibrationCap, CAP_MS)
                refresh()
                true
            }
            "alert" -> alert(context)
            "stop" -> {
                handler.removeCallbacks(vibrationCap)
                wantVibration = false
                refresh()
                cancelVibration(context)
                true
            }
            else -> false
        }
    }

    /** Shu jiringlash ovozsiz (keyingi `ringtone on` gacha): rad etildi, qabul qilindi yoki surildi. */
    fun silence() {
        silenced = true
        refresh()
    }

    /** Hammasi to'xtaydi (`stopAll`, Dart yo'q). */
    fun stop(context: Context) {
        handler.removeCallbacks(soundCap)
        handler.removeCallbacks(vibrationCap)
        wantSound = false
        wantVibration = false
        silenced = false
        refresh()
        cancelVibration(context)
    }

    /** Istak va holatga qarab ovoz va tebranishni yoqadi yoki o'chiradi. */
    fun refresh() {
        val ctx = context ?: return
        // Jiringlash tugadi — "ovozsiz" belgisi keyingisiga o'tmaydi.
        if (!active) silenced = false
        val blocked = silenced || IncomingCallNotifier.isAlerting
        when {
            !wantSound || blocked || !soundAllowed(ctx) -> stopSound(ctx)
            focusLost -> pausePlayback()
            else -> startSound(ctx)
        }
        if (wantVibration && !blocked && vibrationAllowed(ctx)) startVibration(ctx) else stopVibration(ctx)
        watchModes(ctx, active)
        IncomingCallNotifier.refreshLockScreen()
    }

    private fun watchModes(ctx: Context, on: Boolean) {
        val current = modeReceiver
        if (on && current == null) {
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) = refresh()
            }
            val filter = IntentFilter().apply {
                addAction(AudioManager.RINGER_MODE_CHANGED_ACTION)
                addAction(NotificationManager.ACTION_INTERRUPTION_FILTER_CHANGED)
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    ctx.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                } else {
                    ctx.registerReceiver(receiver, filter)
                }
                modeReceiver = receiver
            } catch (e: Exception) {
                // Kuzatilmaydi — holat keyingi o'zgarishda (Dart chaqiruvi) qo'llanadi.
            }
        } else if (!on && current != null) {
            modeReceiver = null
            try {
                ctx.unregisterReceiver(current)
            } catch (e: Exception) {
                // Ro'yxatda yo'q.
            }
        }
    }

    // ── Ovoz ────────────────────────────────────────────────────────────

    private fun startSound(ctx: Context) {
        // Fokus berilmasa (masalan, GSM qo'ng'iroq davom etmoqda) — ohang chalinmaydi.
        if (!holdFocus(ctx)) {
            pausePlayback()
            return
        }
        val tone = ringtone ?: createRingtone(ctx)?.also { ringtone = it } ?: return
        try {
            if (!tone.isPlaying) tone.play()
        } catch (e: Exception) {
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            handler.removeCallbacks(replay)
            handler.postDelayed(replay, REPLAY_CHECK_MS)
        }
    }

    private fun pausePlayback() {
        handler.removeCallbacks(replay)
        try {
            ringtone?.stop()
        } catch (e: Exception) {
            // To'xtagan.
        }
    }

    private fun stopSound(ctx: Context) {
        pausePlayback()
        ringtone = null
        releaseFocus(ctx)
        focusLost = false
    }

    private fun createRingtone(ctx: Context): Ringtone? = try {
        RingtoneManager.getRingtone(ctx, Settings.System.DEFAULT_RINGTONE_URI)?.apply {
            audioAttributes = RING_AUDIO
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) isLooping = true
        }
    } catch (e: Exception) {
        null
    }

    /** true — ovoz fokusi bizda (boshqa ilova musiqasi jiringlash davomida to'xtaydi). */
    private fun holdFocus(ctx: Context): Boolean {
        if (focusHeld) return true
        val audio = ctx.getSystemService(AudioManager::class.java) ?: return true
        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = focusRequest ?: AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(RING_AUDIO)
                .setOnAudioFocusChangeListener(focusListener, handler)
                .build()
                .also { focusRequest = it }
            audio.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(focusListener, AudioManager.STREAM_RING, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        }
        focusHeld = granted == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        return focusHeld
    }

    private fun releaseFocus(ctx: Context) {
        if (!focusHeld) return
        focusHeld = false
        val audio = ctx.getSystemService(AudioManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { audio.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            audio.abandonAudioFocus(focusListener)
        }
    }

    /**
     * Oddiy rejim, qo'ng'iroq ovozi > 0, ohang tanlangan va "Bezovta qilmang" qo'ng'iroqni o'tkazadi.
     * Boshqa qo'ng'iroq davom etayotganda (bizniki yoki GSM) ohang chalinmaydi — faqat tebranish
     * (suhbat ustidan jiringlamasin, uning ovoz fokusi olinmasin).
     */
    private fun soundAllowed(ctx: Context): Boolean {
        val audio = ctx.getSystemService(AudioManager::class.java) ?: return false
        if (audio.mode == AudioManager.MODE_IN_COMMUNICATION || audio.mode == AudioManager.MODE_IN_CALL) return false
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return false
        if (audio.getStreamVolume(AudioManager.STREAM_RING) <= 0) return false
        val hasTone = try {
            RingtoneManager.getActualDefaultRingtoneUri(ctx, RingtoneManager.TYPE_RINGTONE) != null
        } catch (e: Exception) {
            true
        }
        return hasTone && !callsSilencedByDnd(ctx)
    }

    // ── Tebranish ───────────────────────────────────────────────────────

    /** Tebranish rejimi yoki "qo'ng'iroqda tebranish"; jim rejim va "Bezovta qilmang"da — yo'q. */
    private fun vibrationAllowed(ctx: Context): Boolean {
        if (callsSilencedByDnd(ctx)) return false
        val audio = ctx.getSystemService(AudioManager::class.java) ?: return false
        return when (audio.ringerMode) {
            AudioManager.RINGER_MODE_SILENT -> false
            AudioManager.RINGER_MODE_VIBRATE -> true
            // Oddiy rejim: 9+ da tizim "qo'ng'iroqda tebranish" sozlamasini (USAGE_RINGTONE bo'yicha)
            // o'zi qo'llaydi; undan pastida sozlamani o'zimiz o'qiymiz.
            else -> Build.VERSION.SDK_INT >= Build.VERSION_CODES.P || vibrateWhenRinging(ctx)
        }
    }

    @Suppress("DEPRECATION")
    private fun vibrateWhenRinging(ctx: Context): Boolean = try {
        Settings.System.getInt(ctx.contentResolver, Settings.System.VIBRATE_WHEN_RINGING, 0) != 0
    } catch (e: Exception) {
        false
    }

    private fun startVibration(ctx: Context) {
        if (vibrating) return
        val vibrator = vibratorOf(ctx) ?: return
        if (!vibrator.hasVibrator()) return
        try {
            when {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU -> vibrator.vibrate(
                    VibrationEffect.createWaveform(RING_PATTERN, 1),
                    VibrationAttributes.createForUsage(VibrationAttributes.USAGE_RINGTONE),
                )
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O -> {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(VibrationEffect.createWaveform(RING_PATTERN, 1), RING_AUDIO)
                }
                else -> {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(RING_PATTERN, 1, RING_AUDIO)
                }
            }
            vibrating = true
        } catch (e: Exception) {
            // Tebranish yo'q (ruxsat yoki qurilma) — ovoz baribir.
        }
    }

    private fun stopVibration(ctx: Context) {
        if (!vibrating) return
        vibrating = false
        cancelVibration(ctx)
    }

    private fun cancelVibration(ctx: Context) {
        try {
            vibratorOf(ctx)?.cancel()
        } catch (e: Exception) {
            // Tebranmayapti.
        }
    }

    /** Qisqa ikki tebranish (bildirishnoma kabi: jim rejimda — yo'q). */
    private fun alert(ctx: Context): Boolean {
        val audio = ctx.getSystemService(AudioManager::class.java)
        if (audio != null && audio.ringerMode == AudioManager.RINGER_MODE_SILENT) return true
        val vibrator = vibratorOf(ctx) ?: return false
        if (!vibrator.hasVibrator()) return false
        return try {
            when {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU -> vibrator.vibrate(
                    VibrationEffect.createWaveform(ALERT_PATTERN, -1),
                    VibrationAttributes.createForUsage(VibrationAttributes.USAGE_NOTIFICATION),
                )
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O -> {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(VibrationEffect.createWaveform(ALERT_PATTERN, -1), NOTIFY_AUDIO)
                }
                else -> {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(ALERT_PATTERN, -1, NOTIFY_AUDIO)
                }
            }
            // Jiringlash tebranishi (agar bo'lsa) shu bilan almashdi — tugagach qayta boshlanadi.
            if (vibrating) {
                vibrating = false
                handler.postDelayed({ refresh() }, ALERT_PATTERN.sum() + 100L)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun vibratorOf(ctx: Context): Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        ctx.getSystemService(VibratorManager::class.java)?.defaultVibrator
    } else {
        @Suppress("DEPRECATION")
        ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }

    /**
     * "Bezovta qilmang" ilova qo'ng'irog'ini o'tkazmaydi: faqat "muhimlar" rejimida va qo'ng'iroqlar
     * hammadan ruxsat etilganda o'tadi (kontakt va takror qo'ng'iroq qoidalari ilovaga taalluqli emas).
     */
    fun callsSilencedByDnd(ctx: Context): Boolean {
        val manager = ctx.getSystemService(NotificationManager::class.java) ?: return false
        return when (manager.currentInterruptionFilter) {
            NotificationManager.INTERRUPTION_FILTER_ALL, NotificationManager.INTERRUPTION_FILTER_UNKNOWN -> false
            NotificationManager.INTERRUPTION_FILTER_PRIORITY -> {
                val policy = try {
                    manager.notificationPolicy
                } catch (e: Exception) {
                    null
                } ?: return true
                val calls = (policy.priorityCategories and NotificationManager.Policy.PRIORITY_CATEGORY_CALLS) != 0
                !(calls && policy.priorityCallSenders == NotificationManager.Policy.PRIORITY_SENDERS_ANY)
            }
            else -> true
        }
    }
}

/** Gudok va qisqa ohanglar (`res/raw/call_*.wav`), faqat asosiy oqimda. */
internal object CallSounds {
    /** Gudok uchun zaxira chegarasi (chaqiruvchi 60 s kutadi). */
    private const val CAP_MS = 75_000L

    /** Bir vaqtda chalinadigan qisqa ohanglar soni. */
    private const val MAX_TONES = 3

    /** Qo'ng'iroq ovozi yo'li (quloq karnayi / karnay / quloqchin). */
    private val CALL_AUDIO: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    /** Qo'ng'iroqdan tashqarida: bildirishnoma ovozi. */
    private val EVENT_AUDIO: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    private val handler = Handler(Looper.getMainLooper())
    private var ringback: MediaPlayer? = null
    private val tones = ArrayDeque<MediaPlayer>()
    private val ringbackCap = Runnable { stopRingback() }

    fun ringback(ctx: Context, on: Boolean): Boolean {
        handler.removeCallbacks(ringbackCap)
        if (!on) {
            stopRingback()
            return true
        }
        handler.postDelayed(ringbackCap, CAP_MS)
        if (ringback != null) return true
        val player = create(ctx, R.raw.call_ringback, CALL_AUDIO) ?: return false
        player.isLooping = true
        player.setOnErrorListener { mp, _, _ ->
            if (ringback === mp) ringback = null
            release(mp)
            true
        }
        ringback = player
        return start(player)
    }

    fun tone(ctx: Context, kind: String?): Boolean {
        val res = when (kind) {
            "join" -> R.raw.call_join
            "leave" -> R.raw.call_leave
            "end" -> R.raw.call_end
            "newOrder" -> R.raw.call_new_order
            "warning" -> R.raw.call_warning
            else -> return false
        }
        val audio = ctx.getSystemService(AudioManager::class.java)
        val inCall = audio != null &&
            (audio.mode == AudioManager.MODE_IN_COMMUNICATION || audio.mode == AudioManager.MODE_IN_CALL)
        // Qo'ng'iroqdan tashqarida — bildirishnoma ovozi: jim yoki tebranish rejimida chalinmaydi.
        if (!inCall && (audio == null || audio.ringerMode != AudioManager.RINGER_MODE_NORMAL)) return true
        val player = create(ctx, res, if (inCall) CALL_AUDIO else EVENT_AUDIO) ?: return false
        player.setOnCompletionListener { finishTone(it) }
        player.setOnErrorListener { mp, _, _ ->
            finishTone(mp)
            true
        }
        while (tones.size >= MAX_TONES) tones.removeFirstOrNull()?.let { release(it) }
        tones.addLast(player)
        return start(player)
    }

    /** Hammasi: jiringlash, gudok, ohanglar, tebranish va kiruvchi qo'ng'iroq bildirishnomasi. */
    fun stopAll(ctx: Context) {
        CallRinger.stop(ctx)
        handler.removeCallbacks(ringbackCap)
        stopRingback()
        while (tones.isNotEmpty()) release(tones.removeFirst())
        IncomingCallNotifier.cancelAll(ctx)
    }

    private fun stopRingback() {
        handler.removeCallbacks(ringbackCap)
        val player = ringback ?: return
        ringback = null
        release(player)
    }

    private fun finishTone(player: MediaPlayer) {
        tones.remove(player)
        release(player)
    }

    private fun create(ctx: Context, res: Int, attributes: AudioAttributes): MediaPlayer? = try {
        val audio = ctx.getSystemService(AudioManager::class.java)
        val session = audio?.generateAudioSessionId() ?: AudioManager.AUDIO_SESSION_ID_GENERATE
        MediaPlayer.create(ctx, res, attributes, session)
    } catch (e: Exception) {
        null
    }

    private fun start(player: MediaPlayer): Boolean = try {
        player.start()
        true
    } catch (e: Exception) {
        if (ringback === player) ringback = null
        tones.remove(player)
        release(player)
        false
    }

    private fun release(player: MediaPlayer) {
        try {
            player.stop()
        } catch (e: Exception) {
            // Tayyor emas yoki to'xtagan.
        }
        try {
            player.release()
        } catch (e: Exception) {
            // Bo'shatilgan.
        }
    }
}
