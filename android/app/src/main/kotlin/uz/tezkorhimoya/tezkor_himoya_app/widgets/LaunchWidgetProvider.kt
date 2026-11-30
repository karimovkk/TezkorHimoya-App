package uz.tezkorhimoya.tezkor_himoya_app.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.widget.RemoteViews

/**
 * Bosh ekran vidjetlari uchun umumiy asos: ma'lumot ko'rsatmaydi va
 * yangilanmaydi (`updatePeriodMillis="0"`) — tugmalar vidjet qo'shilganda, o'lchami
 * o'zgarganda va ilova yangilanganda o'rnatiladi.
 *
 * Ikki tartib: asosiy va past ([compactBelowDp] dan past vidjet uchun ixcham).
 * Android 12+ — o'lchamlar xaritasi (launcher o'zi tanlaydi, burilganda ham);
 * eskisida — launcher bergan balandlik ([AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT],
 * telefon tik turgandagi balandlik) bo'yicha.
 */
abstract class LaunchWidgetProvider : AppWidgetProvider() {
    /** Shundan past (dp) vidjetda ixcham tartib. */
    protected abstract val compactBelowDp: Float

    /** Tartib va uning tugmalari ([compact] — past variant). */
    protected abstract fun views(context: Context, compact: Boolean): RemoteViews

    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            manager.updateAppWidget(id, responsive(context, manager.getAppWidgetOptions(id)))
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?,
    ) {
        manager.updateAppWidget(appWidgetId, responsive(context, newOptions))
    }

    private fun responsive(context: Context, options: Bundle?): RemoteViews {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Sig'adigan eng kattasi tanlanadi; hech biri sig'masa — eng kichigi.
            return RemoteViews(
                mapOf(
                    SizeF(0f, 0f) to views(context, compact = true),
                    SizeF(0f, compactBelowDp) to views(context, compact = false),
                ),
            )
        }
        val height = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        return views(context, compact = height > 0 && height < compactBelowDp)
    }
}
