package uz.tezkorhimoya.tezkor_himoya_app.privacy

import android.app.Activity
import android.view.WindowManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Hujjat namunasini ekran rasmi va yozuvdan himoya qilish (kanal
 * `tezkor/screen_privacy`, Dart: `lib/core/platform/screen_privacy_channel.dart`).
 *
 * `setSecure {on}` → oynaga `FLAG_SECURE` qo'yiladi yoki olinadi va
 * `{secure, layer, captured}` qaytariladi. `FLAG_SECURE` ekran rasmini
 * (tizim "xavfsizlik siyosati" xabarini o'zi ko'rsatadi), ekran yozuvini
 * (MediaProjection — qora), boshqa ekranga uzatishni va "So'nggi ilovalar"
 * rasmini taqiqlaydi.
 *
 * Ilovada `FLAG_SECURE` ning yagona egasi shu plagin (Dart tomonda —
 * `ScreenPrivacyController`, bir nechta egasi hisobi bilan). Activity qayta
 * yaratilsa (burilish va h.k.) istak qayta qo'llanadi. Hech narsa log qilinmaydi.
 */
class ScreenPrivacyPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    private var wanted = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        if (wanted) apply()
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        if (wanted) apply()
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setSecure" -> {
                wanted = call.argument<Boolean>("on") ?: false
                val applied = apply()
                result.success(
                    mapOf(
                        "secure" to (wanted && applied),
                        "layer" to applied,
                        "captured" to false,
                    ),
                )
            }
            else -> result.notImplemented()
        }
    }

    /** Istakni oynaga qo'llaydi; true — oyna bor va bayroq istakka mos. */
    private fun apply(): Boolean {
        val window = activity?.window ?: return false
        return try {
            if (wanted) {
                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            } else {
                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            val set = (window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE) != 0
            set == wanted
        } catch (e: Exception) {
            // Xato matni qaytarilmaydi — Dart himoya tasdiqlanmagan deb hisoblaydi.
            false
        }
    }

    private companion object {
        const val CHANNEL = "tezkor/screen_privacy"
    }
}
