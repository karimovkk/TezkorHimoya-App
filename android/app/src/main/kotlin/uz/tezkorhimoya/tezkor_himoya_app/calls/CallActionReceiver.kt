package uz.tezkorhimoya.tezkor_himoya_app.calls

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Davom etayotgan qo'ng'iroq bildirishnomasidagi tugmalar ([CallForegroundService]):
 * "Ovozni o'chirish/yoqish" → Dart `action {name: mute}` (mikrofonni almashtirish),
 * "Tugatish" → `action {name: end}` (qo'ng'iroqni yopish). Holatni Dart o'zgartiradi va
 * `update`/`stop` bilan qaytaradi — bu yerda hech narsa taxmin qilinmaydi.
 *
 * Eksport qilinmagan: Intent faqat ilovaning o'z PendingIntent'idan keladi. Activity
 * ochmaydi (Android 12+ bildirishnoma "trampolini" taqiqi). Hech narsa log qilinmaydi.
 */
class CallActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val name = when (intent.action) {
            ACTION_MUTE -> "mute"
            ACTION_END -> "end"
            else -> return
        }
        CallDevicePlugin.onNotificationAction(context.applicationContext, name)
    }

    companion object {
        const val ACTION_MUTE = "uz.tezkorhimoya.tezkor_himoya_app.call.MUTE"
        const val ACTION_END = "uz.tezkorhimoya.tezkor_himoya_app.call.END"
    }
}
