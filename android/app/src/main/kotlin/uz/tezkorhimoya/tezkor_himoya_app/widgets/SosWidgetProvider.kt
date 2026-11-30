package uz.tezkorhimoya.tezkor_himoya_app.widgets

import android.content.Context
import android.widget.RemoteViews
import uz.tezkorhimoya.tezkor_himoya_app.R
import uz.tezkorhimoya.tezkor_himoya_app.launch.LaunchIntents

/**
 * Bosh ekran vidjeti "Shoshilinch yordam" (2×2, `res/layout/widget_sos.xml`,
 * past variant — `widget_sos_compact.xml`): butun vidjet — bitta tugma, ilovani
 * SOS sahifasida ochadi (`tezkorhimoya://open?to=sos` →
 * [uz.tezkorhimoya.tezkor_himoya_app.launch.LaunchPlugin] → Dart'dagi yagona
 * darvoza: sessiya, rol, roziliklar, ilova qulfi). Matnlar XML'da — qurilma tili
 * o'zgarsa launcher o'zi yangilaydi.
 */
class SosWidgetProvider : LaunchWidgetProvider() {
    override val compactBelowDp = 130f

    override fun views(context: Context, compact: Boolean): RemoteViews {
        val layout = if (compact) R.layout.widget_sos_compact else R.layout.widget_sos
        return RemoteViews(context.packageName, layout).apply {
            setOnClickPendingIntent(android.R.id.background, LaunchIntents.pending(context, "sos", REQUEST_SOS))
        }
    }

    private companion object {
        /** [LaunchIntents] dagi barqaror kod (sos — 102). */
        const val REQUEST_SOS = 102
    }
}
