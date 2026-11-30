package uz.tezkorhimoya.tezkor_himoya_app.calls

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Ilova fonda (jarayon tirik) bo'lganda kiruvchi qo'ng'iroq — kanal `tezkor/call_notify` (Dart:
 * `lib/core/platform/call_notify.dart`; faqat Android, iOS'da kanal yo'q). Ishni
 * [IncomingCallNotifier] qiladi, bu yerda — kanal va Activity hayot sikli.
 *
 * Dart → Android. Javob doim bool; xato ham false, istisno qaytmaydi:
 * - `showIncoming {callId, roomId, callType, title, caller, kind, timeoutSec}` — telefon
 *   qo'ng'irog'idek bildirishnoma: ism (`caller`, bo'lmasa `title`, bo'lmasa "Tezkor Himoya"),
 *   turi (`callType: audio|video`, `kind: meet` — uchrashuvga taklif, `support` — yordam
 *   xizmati), `timeoutSec` (standart 60, 5…120) dan keyin o'zi yo'qoladi. Ilova ko'rinib turgan
 *   bo'lsa bildirishnoma chiqmaydi (fonga o'tganda chiqadi) — true. false — bildirishnomalar
 *   o'chiq yoki `callId` yo'q.
 * - `cancel {callId}` — jiringlash tugadi: bildirishnoma (va uning ohangi) yo'qoladi.
 * - `canFullScreen` — to'liq ekranli qo'ng'iroq mumkinmi (Android 14+ ruxsati, bildirishnomalar
 *   va "Kiruvchi qo'ng'iroqlar" kanali yoqilgan).
 * - `openFullScreenSettings` — tegishli sozlama sahifasi; true — ochildi.
 * - `holdOverLock {on}` — qabul qilingan qo'ng'iroq davomida ilova telefon qulfi ustida qolsin
 *   (Dart "Qabul qilish"dan OLDIN yuboradi — ohang to'xtaganda ilova qulf ortiga tushmasin);
 *   false — qo'ng'iroq tugadi yoki qabul qilinmadi.
 * - `isOverLock` — ilova hozir telefon qulfi ustida ko'rinmoqdami.
 * - `dismissKeyguard` — "Qulfni ochish": tizim qulf ochish oynasi; true — qulf ochildi.
 *
 * Android → Dart: `answer|decline|opened {callId, roomId, callType, kind}` — "Javob", "Rad etish",
 * bildirishnoma (to'liq ekran) orqali ochildi yoki ilova ochilganda jiringlash ilova ichiga
 * o'tdi; `overLock {on}` — ilova telefon qulfi ustida ko'rina boshladi / endi emas (Dart
 * ma'lumotni yopib, faqat qo'ng'iroqni ko'rsatadi). Dart tinglovchisi hali o'rnatilmagan
 * bo'lsa — qisqa vaqt qayta yuboriladi.
 *
 * Hech narsa log qilinmaydi.
 */
class CallNotifyPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var binding: ActivityPluginBinding? = null
    private var lifecycle: Lifecycle? = null
    private val handler = Handler(Looper.getMainLooper())

    private val lifecycleObserver = LifecycleEventObserver { _, event ->
        val ctx = context ?: return@LifecycleEventObserver
        when (event) {
            Lifecycle.Event.ON_START -> IncomingCallNotifier.onForeground(ctx, true)
            Lifecycle.Event.ON_STOP -> IncomingCallNotifier.onForeground(ctx, false)
            else -> Unit
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
        IncomingCallNotifier.attach(binding.applicationContext) { method, args -> send(method, args, 0) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        handler.removeCallbacksAndMessages(null)
        // Dart (qo'ng'iroq mantig'i) yo'q — javob berib bo'lmaydigan jiringlash qolmasin.
        context?.let { IncomingCallNotifier.reset(it) }
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = attach(binding)

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = attach(binding)

    override fun onDetachedFromActivityForConfigChanges() = detach()

    override fun onDetachedFromActivity() = detach()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = context
        if (call.method == "dismissKeyguard") {
            // Javob tizim oynasi yopilgach (bir marta).
            var answered = false
            try {
                IncomingCallNotifier.dismissKeyguard { ok ->
                    if (!answered) {
                        answered = true
                        result.success(ok)
                    }
                }
            } catch (e: Exception) {
                if (!answered) {
                    answered = true
                    result.success(false)
                }
            }
            return
        }
        val answer: Boolean? = try {
            when (call.method) {
                "showIncoming" -> ctx != null && showIncoming(ctx, call)
                "cancel" -> ctx != null && IncomingCallNotifier.cancel(ctx, idOf(call.argument<Any>("callId")))
                "canFullScreen" -> ctx != null && IncomingCallNotifier.canFullScreen(ctx)
                "holdOverLock" -> IncomingCallNotifier.holdOverLock(call.argument<Any>("on") == true)
                "isOverLock" -> IncomingCallNotifier.isOverLock()
                "openFullScreenSettings" -> {
                    val starter = binding?.activity ?: ctx
                    starter != null && IncomingCallNotifier.openFullScreenSettings(starter)
                }
                else -> null
            }
        } catch (e: Exception) {
            // Xato matni (qurilma ma'lumoti) qaytarilmaydi.
            false
        }
        if (answer == null) result.notImplemented() else result.success(answer)
    }

    private fun showIncoming(ctx: Context, call: MethodCall): Boolean {
        val callId = idOf(call.argument<Any>("callId"))
        if (callId.isEmpty()) return false
        val caller = textOf(call.argument<Any>("caller"))
        return IncomingCallNotifier.show(
            ctx,
            callId = callId,
            roomId = idOf(call.argument<Any>("roomId")),
            video = (call.argument<Any>("callType") as? String)?.trim()?.lowercase() == "video",
            kind = (call.argument<Any>("kind") as? String)?.trim()?.lowercase().orEmpty(),
            name = caller.ifEmpty { textOf(call.argument<Any>("title")) },
            timeoutSec = (call.argument<Any>("timeoutSec") as? Number)?.toInt(),
        )
    }

    private fun attach(binding: ActivityPluginBinding) {
        this.binding = binding
        val owner = binding.activity as? LifecycleOwner ?: return
        // Kuzatuvchi joriy holatni darhol oladi (ON_START — ilova ko'rinib turibdi).
        lifecycle = owner.lifecycle.also { it.addObserver(lifecycleObserver) }
    }

    private fun detach() {
        lifecycle?.removeObserver(lifecycleObserver)
        lifecycle = null
        binding = null
    }

    /** Dart'ga hodisa. Tinglovchi hali yo'q bo'lsa (ilova endi ochilmoqda) — qisqa vaqt qayta. */
    private fun send(method: String, args: Map<String, Any?>, attempt: Int) {
        val target = channel ?: return
        target.invokeMethod(
            method,
            args,
            object : MethodChannel.Result {
                override fun success(result: Any?) = Unit

                override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) = retry()

                override fun notImplemented() = retry()

                private fun retry() {
                    if (attempt + 1 >= MAX_ATTEMPTS) return
                    handler.postDelayed({ send(method, args, attempt + 1) }, RETRY_MS)
                }
            },
        )
    }

    private companion object {
        const val CHANNEL = "tezkor/call_notify"

        /** Dart tinglovchisini kutish: 12 × 250 ms = 3 s. */
        const val MAX_ATTEMPTS = 12
        const val RETRY_MS = 250L

        /** Bildirishnomadagi ism uzunligi (belgi). */
        const val MAX_NAME = 64

        /** Boshqaruv va yo'nalish belgilari (ismni buzib ko'rsatmasin). */
        val UNSAFE = Regex("[\\p{Cc}\\u2028\\u2029\\u202A-\\u202E\\u2066-\\u2069]+")

        fun idOf(raw: Any?): String = when (raw) {
            is String -> raw.trim()
            is Number -> raw.toLong().toString()
            else -> ""
        }

        fun textOf(raw: Any?): String {
            val text = (raw as? String).orEmpty().replace(UNSAFE, " ").trim()
            if (text.codePointCount(0, text.length) <= MAX_NAME) return text
            return text.substring(0, text.offsetByCodePoints(0, MAX_NAME)).trimEnd() + "…"
        }
    }
}
