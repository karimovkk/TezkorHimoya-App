package uz.tezkorhimoya.tezkor_himoya_app.calls

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Kiruvchi qo'ng'iroq bildirishnomasi ([IncomingCallNotifier]): "Rad etish" → bildirishnoma va
 * ohang darhol yo'qoladi, Dart `decline` (backendga rad etishni Dart yozadi); bildirishnoma surib
 * tashlansa — shu qo'ng'iroq ovozsiz. "Javob" bu yerdan o'tmaydi: u Activity'ni bevosita ochadi
 * (Android 12+ bildirishnoma "trampolini" taqiqi).
 *
 * Eksport qilinmagan: Intent faqat ilovaning o'z PendingIntent'idan keladi. Activity ochmaydi.
 * Jarayon qayta ishga tushgan bo'lsa (ro'yxat bo'sh) — eskirgan bildirishnoma olib tashlanadi,
 * xolos. Hech narsa log qilinmaydi.
 */
class IncomingCallActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val callId = intent.getStringExtra(IncomingCallNotifier.EXTRA_CALL_ID).orEmpty()
        if (callId.isEmpty()) return
        when (intent.action) {
            ACTION_DECLINE -> IncomingCallNotifier.onDecline(context.applicationContext, callId)
            ACTION_DISMISS -> IncomingCallNotifier.onDismiss(callId)
        }
    }

    companion object {
        const val ACTION_DECLINE = "uz.tezkorhimoya.tezkor_himoya_app.call.RING_DECLINE"
        const val ACTION_DISMISS = "uz.tezkorhimoya.tezkor_himoya_app.call.RING_DISMISS"
    }
}
