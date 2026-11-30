package uz.tezkorhimoya.tezkor_himoya_app.calls

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.view.WindowManager
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Qo'ng'iroq paytida qurilma holati — kanal `tezkor/call_device` (Dart:
 * `lib/core/platform/call_device.dart`, iOS: `ios/Runner/CallDeviceBridge.swift`).
 *
 * Dart → Android. Javob doim bool (true — bajarildi); xato ham false, istisno qaytmaydi:
 * - `start {title, video, startedAtMs, muted}` — qo'ng'iroq ulandi: old fon xizmati va
 *   doimiy bildirishnoma ([CallForegroundService]; `title` — faqat suhbatdosh ismi,
 *   `startedAtMs` — epoch ms yoki null). Ilova fonda yoki mikrofon ruxsati hali yo'q
 *   bo'lsa — false, lekin istak eslab qolinadi: ilova ko'ringanda yoki ruxsat javobidan
 *   keyin xizmat o'zi boshlanadi. Qayta `start` — yangilash.
 * - `update {title?, video?, startedAtMs?, muted?}` — faqat berilgan maydonlar
 *   (`startedAtMs: null` — taymer olib tashlanadi); qo'ng'iroq yo'q bo'lsa false.
 * - `stop` — xizmat va bildirishnoma yo'qoladi; ekran yoniqligi va yaqinlik sensori ham o'chadi.
 * - `keepScreenOn {on}` — `FLAG_KEEP_SCREEN_ON` (video qo'ng'iroqda ekran o'chmaydi).
 * - `proximity {on}` — `PROXIMITY_SCREEN_OFF_WAKE_LOCK` (audio: quloqqa tutganda ekran
 *   o'chadi, yonoq tugma bosmaydi); sensor bo'lmasa false. O'chirilganda ekran telefon
 *   quloqdan uzoqlashgandagina yonadi.
 * - `ensureBluetoothPermission` — Android 12+ `BLUETOOTH_CONNECT` (LiveKit Bluetooth
 *   quloqchinni ko'rishi uchun; ulanishdan oldin so'rash kerak): bor bo'lsa darhol true,
 *   bo'lmasa tizim oynasi; Android 11 va pastida true.
 * - `requestNotificationPermission` — Android 13+ `POST_NOTIFICATIONS` (rad etilsa ham
 *   xizmat ishlaydi, bildirishnoma faqat tizim "faol ilovalar" ro'yxatida); pastida —
 *   ilova bildirishnomalari yoqilganmi.
 *
 * Android → Dart: `action {name: mute|end}` — bildirishnoma tugmasi ([CallActionReceiver]).
 *
 * Hech narsa log qilinmaydi.
 */
class CallDevicePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener {
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var binding: ActivityPluginBinding? = null
    private var lifecycle: Lifecycle? = null

    /** Ilova ko'rinib turibdi (Activity STARTED): old fon xizmati faqat shunda boshlanadi. */
    private var foreground = false

    private var keepScreenOn = false
    private var proximityWanted = false
    private var proximityLock: PowerManager.WakeLock? = null

    /** Javob kutayotgan ruxsat so'rovlari: so'rov kodi → Dart javoblari (bir vaqtda bitta oyna). */
    private val waiting = mutableMapOf<Int, MutableList<MethodChannel.Result>>()

    private val lifecycleObserver = LifecycleEventObserver { _, event ->
        when (event) {
            Lifecycle.Event.ON_START, Lifecycle.Event.ON_RESUME -> {
                foreground = true
                resume()
            }
            Lifecycle.Event.ON_STOP, Lifecycle.Event.ON_DESTROY -> foreground = false
            else -> Unit
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
        active = this
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val wasActive = active === this
        if (wasActive) active = null
        channel?.setMethodCallHandler(null)
        channel = null
        // Dart (va qo'ng'iroq) yo'q — xizmat, bildirishnoma va sensor qolib ketmasin.
        if (wasActive) context?.let { CallForegroundService.finish(it) }
        proximityWanted = false
        releaseProximity()
        answerAll(false)
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = attach(binding)

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = attach(binding)

    // Burilish va h.k.: ochiq ruxsat oynasi yangi Activity'ga javob beradi — kutayotganlar qoladi.
    override fun onDetachedFromActivityForConfigChanges() = detach(keepRequests = true)

    override fun onDetachedFromActivity() = detach(keepRequests = false)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ensureBluetoothPermission" ->
                request(Manifest.permission.BLUETOOTH_CONNECT, Build.VERSION_CODES.S, REQUEST_BLUETOOTH, result) {
                    true
                }
            "requestNotificationPermission" ->
                request(Manifest.permission.POST_NOTIFICATIONS, Build.VERSION_CODES.TIRAMISU, REQUEST_NOTIFY, result) {
                    notificationsEnabled()
                }
            else -> {
                val answer = try {
                    handle(call)
                } catch (e: Exception) {
                    // Xato matni (qurilma ma'lumoti) qaytarilmaydi.
                    false
                }
                if (answer == null) result.notImplemented() else result.success(answer)
            }
        }
    }

    /** Darhol javob beradigan usullar; null — noma'lum usul. */
    private fun handle(call: MethodCall): Boolean? {
        val ctx = context
        return when (call.method) {
            "start" -> {
                if (ctx == null) return false
                CallForegroundService.current = OngoingCall(
                    title = titleOf(call.argument<Any>("title")),
                    video = call.argument<Any>("video") == true,
                    startedAtMs = millisOf(call.argument<Any>("startedAtMs")),
                    muted = call.argument<Any>("muted") == true,
                )
                CallForegroundService.cancelExpectEnd()
                CallForegroundService.sync(ctx, foreground, refresh = true)
            }
            "update" -> {
                val now = CallForegroundService.current
                if (ctx == null || now == null) return false
                CallForegroundService.current = now.copy(
                    title = if (call.hasArgument("title")) titleOf(call.argument<Any>("title")) else now.title,
                    video = if (call.hasArgument("video")) call.argument<Any>("video") == true else now.video,
                    startedAtMs = if (call.hasArgument("startedAtMs")) {
                        millisOf(call.argument<Any>("startedAtMs"))
                    } else {
                        now.startedAtMs
                    },
                    muted = if (call.hasArgument("muted")) call.argument<Any>("muted") == true else now.muted,
                )
                CallForegroundService.sync(ctx, foreground, refresh = true)
            }
            "stop" -> {
                if (ctx != null) CallForegroundService.finish(ctx)
                keepScreenOn = false
                applyKeepScreenOn()
                proximityWanted = false
                releaseProximity()
                true
            }
            "keepScreenOn" -> {
                keepScreenOn = call.argument<Any>("on") == true
                applyKeepScreenOn()
            }
            "proximity" -> {
                proximityWanted = call.argument<Any>("on") == true
                applyProximity()
            }
            else -> null
        }
    }

    private fun attach(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
        val owner = binding.activity as? LifecycleOwner
        if (owner != null) {
            // Kuzatuvchi joriy holatni darhol oladi (ON_START/ON_RESUME → [resume]).
            lifecycle = owner.lifecycle.also { it.addObserver(lifecycleObserver) }
        } else {
            foreground = true
            resume()
        }
        applyKeepScreenOn()
    }

    private fun detach(keepRequests: Boolean) {
        lifecycle?.removeObserver(lifecycleObserver)
        lifecycle = null
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
        foreground = false
        if (!keepRequests) answerAll(false)
    }

    /** Ilova ko'rindi yoki ruxsat javobi keldi: kechiktirilgan xizmat boshlanadi, turi yangilanadi. */
    private fun resume() {
        val ctx = context ?: return
        CallForegroundService.sync(ctx, foreground, refresh = false)
        // Uzoq qo'ng'iroqda qulf muddati tugagan bo'lishi mumkin.
        if (proximityWanted) applyProximity()
    }

    /** true — oynaga qo'llandi (oyna yo'q bo'lsa faqat o'chirish "bajarildi"; yoqish ulanganda qo'llanadi). */
    private fun applyKeepScreenOn(): Boolean {
        val window = binding?.activity?.window ?: return !keepScreenOn
        if (keepScreenOn) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
        return true
    }

    /** true — istak bajarildi (yoqishda: sensor bor va qulf olingan). */
    private fun applyProximity(): Boolean {
        if (!proximityWanted) {
            releaseProximity()
            return true
        }
        val power = context?.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return false
        if (!power.isWakeLockLevelSupported(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK)) return false
        val lock = proximityLock
            ?: power.newWakeLock(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK, WAKE_LOCK_TAG).also {
                it.setReferenceCounted(false)
                proximityLock = it
            }
        if (!lock.isHeld) lock.acquire(PROXIMITY_MAX_MS)
        return lock.isHeld
    }

    private fun releaseProximity() {
        val lock = proximityLock ?: return
        try {
            // Telefon hali quloqda bo'lsa ekran u uzoqlashgandagina yonadi (tizim "telefon" ilovasidagidek).
            if (lock.isHeld) lock.release(PowerManager.RELEASE_FLAG_WAIT_FOR_NO_PROXIMITY)
        } catch (e: Exception) {
            // Muddati tugab bo'shagan.
        }
    }

    /**
     * Ruxsat: [sinceSdk] dan pastda — [below]; berilgan — true; aks holda tizim oynasi
     * (bir vaqtda bitta, qayta so'rov o'sha javobni kutadi). Activity yo'q — false.
     */
    private fun request(
        permission: String,
        sinceSdk: Int,
        code: Int,
        result: MethodChannel.Result,
        below: () -> Boolean,
    ) {
        var registered = false
        try {
            val ctx = context
            when {
                ctx == null -> result.success(false)
                Build.VERSION.SDK_INT < sinceSdk -> result.success(below())
                ctx.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED -> result.success(true)
                else -> {
                    val activity = binding?.activity
                    val queue = waiting[code]
                    when {
                        activity == null -> result.success(false)
                        queue != null -> queue.add(result)
                        else -> {
                            waiting[code] = mutableListOf(result)
                            registered = true
                            activity.requestPermissions(arrayOf(permission), code)
                        }
                    }
                }
            }
        } catch (e: Exception) {
            if (registered) answer(code, false) else result.success(false)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        // Har qanday ruxsat javobidan keyin (masalan, mikrofon) kechiktirilgan xizmat boshlanishi mumkin.
        resume()
        if (!waiting.containsKey(requestCode)) return false
        answer(requestCode, grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED })
        return true
    }

    private fun answer(code: Int, granted: Boolean) {
        waiting.remove(code)?.forEach {
            try {
                it.success(granted)
            } catch (e: Exception) {
                // Javob allaqachon yuborilgan yoki engine yopilgan — qolganlariga ta'sir qilmasin.
            }
        }
    }

    private fun answerAll(granted: Boolean) {
        waiting.keys.toList().forEach { answer(it, granted) }
    }

    private fun notificationsEnabled(): Boolean =
        context?.getSystemService(NotificationManager::class.java)?.areNotificationsEnabled() ?: false

    internal companion object {
        private const val CHANNEL = "tezkor/call_device"

        // Ruxsat so'rov kodlari (FragmentActivity: 16 bitdan oshmasin).
        private const val REQUEST_BLUETOOTH = 4211
        private const val REQUEST_NOTIFY = 4212

        private const val WAKE_LOCK_TAG = "TezkorHimoya:call_proximity"

        /** Yaqinlik qulfi muddati (ilova ko'ringanda yangilanadi). */
        private const val PROXIMITY_MAX_MS = 6 * 60 * 60 * 1000L

        /** Bildirishnomadagi ism uzunligi (belgi). */
        private const val MAX_TITLE = 64

        /** Boshqaruv va yo'nalish belgilari (ismni buzib ko'rsatmasin). */
        private val UNSAFE = Regex("[\\p{Cc}\\u2028\\u2029\\u202A-\\u202E\\u2066-\\u2069]+")

        /** Dart'ga ulangan nusxa (engine bitta). */
        private var active: CallDevicePlugin? = null

        /**
         * Bildirishnoma tugmasi → Dart. Qo'ng'iroq yoki Dart yo'q bo'lsa (eskirgan
         * bildirishnoma) — u olib tashlanadi. "Tugatish"dan keyin Dart `stop` yubormasa —
         * zaxira ([CallForegroundService.expectEnd]).
         */
        fun onNotificationAction(context: Context, name: String) {
            val channel = active?.channel
            if (CallForegroundService.current == null || channel == null) {
                CallForegroundService.finish(context)
                return
            }
            channel.invokeMethod("action", mapOf("name" to name))
            if (name == "end") CallForegroundService.expectEnd(context)
        }

        private fun titleOf(raw: Any?): String {
            val text = (raw as? String).orEmpty().replace(UNSAFE, " ").trim()
            if (text.codePointCount(0, text.length) <= MAX_TITLE) return text
            return text.substring(0, text.offsetByCodePoints(0, MAX_TITLE)).trimEnd() + "…"
        }

        private fun millisOf(raw: Any?): Long? = (raw as? Number)?.toLong()?.takeIf { it > 0 }
    }
}
