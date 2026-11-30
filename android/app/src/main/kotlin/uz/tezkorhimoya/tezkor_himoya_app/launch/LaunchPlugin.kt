package uz.tezkorhimoya.tezkor_himoya_app.launch

import android.content.Intent
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Tashqaridan ochishlar (bosh ekran vidjetlari, Google Assistant —
 * `res/xml/shortcuts.xml`, boshqa aniq Intent'lar) → Flutter. Kanal:
 * `tezkor/launch` (iOS'dagi `LaunchBridge.swift` bilan bir xil shartnoma).
 *
 * Dart → Android: `take` → `{to, source}` yoki null (o'rin bo'shaydi).
 * Android → Dart: `opened` — faqat signal (ma'lumotni Dart `take` bilan
 * oladi; sovuq ishga tushishda ham yo'qolmaydi).
 *
 * Intent: `tezkorhimoya://open?to=<kalit>`. Undan faqat manzil olinadi
 * (`^[a-z_]{1,24}$`, boshqasi — `home`): Activity eksport qilingan, Intent'ni
 * istalgan ilova yuborishi mumkin — u hech narsa yubormaydi, savol ham
 * keltirmaydi. Tezkor menyu (`quick_actions` plagini) bu yerdan o'tmaydi.
 */
class LaunchPlugin :
    FlutterPlugin,
    ActivityAware,
    PluginRegistry.NewIntentListener,
    MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var activity: ActivityPluginBinding? = null
    private var pending: Map<String, String>? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attach(binding)
        handle(binding.activity.intent, initial = true)
    }

    // Burilish va h.k.: Intent o'sha — qayta ko'rib chiqilmaydi.
    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = attach(binding)

    override fun onDetachedFromActivityForConfigChanges() = detach()

    override fun onDetachedFromActivity() = detach()

    override fun onNewIntent(intent: Intent): Boolean = handle(intent, initial = false)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "take" -> {
                result.success(pending)
                pending = null
            }
            else -> result.notImplemented()
        }
    }

    private fun attach(binding: ActivityPluginBinding) {
        activity = binding
        binding.addOnNewIntentListener(this)
    }

    private fun detach() {
        activity?.removeOnNewIntentListener(this)
        activity = null
    }

    private fun handle(intent: Intent?, initial: Boolean): Boolean {
        if (intent == null) return false
        // Vazifaning eski Intent'i — sahifa qayta ochilmasin: "So'nggi
        // ilovalar"dan qayta qurilgan vazifa (FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY)
        // yoki jarayon o'lgandan keyingi tiklanish (MainActivity.onCreate
        // EXTRA_HANDLED qo'yadi — tizim Activity'ni asl Intent bilan qayta yaratadi,
        // bu yerda qo'yilgan belgi unda bo'lmaydi).
        if (initial && (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0) return false
        if (intent.getBooleanExtra(EXTRA_HANDLED, false)) return false
        val data = intent.data ?: return false
        if (!SCHEME.equals(data.scheme, ignoreCase = true) || !HOST.equals(data.host, ignoreCase = true)) return false
        val raw = data.getQueryParameter("to")
        val to = if (raw != null && KEY.matches(raw)) raw else "home"
        val source = if (intent.getStringExtra(EXTRA_SOURCE) == "widget") "widget" else "shortcut"
        intent.putExtra(EXTRA_HANDLED, true)
        pending = mapOf("to" to to, "source" to source)
        channel?.invokeMethod("opened", null)
        return true
    }

    companion object {
        private const val CHANNEL = "tezkor/launch"
        const val SCHEME = "tezkorhimoya"
        const val HOST = "open"

        /** Vidjet Intent'idagi manba belgisi ([LaunchIntents]). */
        const val EXTRA_SOURCE = "tezkor.launch.source"

        /** Intent ko'rib chiqilgan — qayta ochilmaydi (MainActivity tiklanishda ham qo'yadi). */
        const val EXTRA_HANDLED = "tezkor.launch.handled"
        private val KEY = Regex("^[a-z_]{1,24}$")
    }
}
