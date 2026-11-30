package uz.tezkorhimoya.tezkor_himoya_app.launch

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import uz.tezkorhimoya.tezkor_himoya_app.MainActivity

/**
 * Bosh ekran vidjetlari tugmalari uchun ilovani ochuvchi Intent'lar
 * (`tezkorhimoya://open?to=<kalit>`, [LaunchPlugin] qabul qiladi).
 *
 * Aniq Intent (MainActivity) — manifestda VIEW filtri yo'q, brauzer bu
 * havolani ocha olmaydi. `NEW_TASK | CLEAR_TOP | SINGLE_TOP`: ilova fonda
 * bo'lsa o'sha vazifa ishlatiladi (ikkinchi nusxa ochilmaydi).
 *
 * So'rov kodlari barqaror: home 100, ai 101, sos 102, urgent 103.
 */
object LaunchIntents {
    fun pending(context: Context, key: String, requestCode: Int): PendingIntent {
        val intent =
            Intent(Intent.ACTION_VIEW, Uri.parse("tezkorhimoya://open?to=$key"), context, MainActivity::class.java)
                .putExtra(LaunchPlugin.EXTRA_SOURCE, "widget")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
