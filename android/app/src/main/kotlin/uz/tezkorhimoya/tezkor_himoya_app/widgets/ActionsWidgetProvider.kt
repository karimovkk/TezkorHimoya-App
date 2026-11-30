package uz.tezkorhimoya.tezkor_himoya_app.widgets

import android.content.Context
import android.widget.RemoteViews
import uz.tezkorhimoya.tezkor_himoya_app.R
import uz.tezkorhimoya.tezkor_himoya_app.launch.LaunchIntents

/**
 * Bosh ekran vidjeti "Tezkor amallar" (4×2, `res/layout/widget_actions.xml`, past
 * variant — `widget_actions_compact.xml`): uchta tugma — AI'ga savol, Shoshilinch
 * yordam, Tezkor advokat; qolgan joy (sarlavha, oraliqlar) — bosh sahifa. Har biri
 * ilovani `tezkorhimoya://open?to=<kalit>` bilan ochadi
 * ([uz.tezkorhimoya.tezkor_himoya_app.launch.LaunchPlugin] → Dart'dagi yagona
 * darvoza).
 */
class ActionsWidgetProvider : LaunchWidgetProvider() {
    override val compactBelowDp = 125f

    override fun views(context: Context, compact: Boolean): RemoteViews {
        val layout = if (compact) R.layout.widget_actions_compact else R.layout.widget_actions
        return RemoteViews(context.packageName, layout).apply {
            setOnClickPendingIntent(android.R.id.background, LaunchIntents.pending(context, "home", REQUEST_HOME))
            setOnClickPendingIntent(R.id.widget_ai, LaunchIntents.pending(context, "ai", REQUEST_AI))
            setOnClickPendingIntent(R.id.widget_sos, LaunchIntents.pending(context, "sos", REQUEST_SOS))
            setOnClickPendingIntent(R.id.widget_urgent, LaunchIntents.pending(context, "urgent", REQUEST_URGENT))
        }
    }

    private companion object {
        /** [LaunchIntents] dagi barqaror kodlar: home 100, ai 101, sos 102, urgent 103. */
        const val REQUEST_HOME = 100
        const val REQUEST_AI = 101
        const val REQUEST_SOS = 102
        const val REQUEST_URGENT = 103
    }
}
