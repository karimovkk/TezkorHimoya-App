package uz.tezkorhimoya.tezkor_himoya_app.calls

import android.app.Activity
import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Person
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.WindowManager
import uz.tezkorhimoya.tezkor_himoya_app.MainActivity
import uz.tezkorhimoya.tezkor_himoya_app.R
import uz.tezkorhimoya.tezkor_himoya_app.launch.LaunchPlugin
import java.lang.ref.WeakReference

/** Jiringlayotgan kiruvchi qo'ng'iroq (faqat asosiy oqimda). */
internal class IncomingRing(val callId: String) {
    var roomId = ""
    var video = false

    /** Dart'dagi tur: `chat` | `meet` | `support` | … (matn shunga qarab). */
    var kind = ""

    /** Bildirishnomadagi ism (bo'sh emas). */
    var name = ""

    /** Jiringlash tugaydigan payt (`SystemClock.elapsedRealtime`). */
    var expiresAt = 0L

    /** Bildirishnoma ko'rsatilgan (o'zi jiringlayapti). */
    var posted = false

    /** Ko'rsatilgani to'liq ekranli (CallStyle) — yangilanganda ham shu ko'rinish qoladi. */
    var fullScreen = false

    /** Dart'ga `opened` yuborilgan (ilova ichidagi ekran ko'rsatadi). */
    var opened = false

    /** Foydalanuvchi bildirishnomani surib tashladi — qayta chiqarilmaydi. */
    var dismissed = false
}

/**
 * Ilova fonda (jarayon tirik) bo'lganda kiruvchi qo'ng'iroq — telefon qo'ng'irog'idek
 * bildirishnoma (kanal `calls_incoming`) va ekran qulfi ustida ilova. Dart bilan aloqa —
 * [CallNotifyPlugin] (kanal `tezkor/call_notify`), tugmalar — [IncomingCallActionReceiver],
 * ochilish — [MainActivity] ([handleIntent]).
 *
 * - Bildirishnoma: Android 12+ da `CallStyle.forIncomingCall` (tizimning yashil "Javob" va
 *   qizil "Rad etish" tugmalari, ism), pastida oddiy bildirishnoma va ikki tugma. Kanal —
 *   `IMPORTANCE_HIGH`, telefonning qo'ng'iroq ohangi (`USAGE_NOTIFICATION_RINGTONE`) va
 *   tebranish; `FLAG_INSISTENT` — yopilguncha jiringlaydi; `setTimeoutAfter` — Dart bermagan
 *   bo'lsa 60 s da tizim o'zi olib tashlaydi (jarayon muzlatilgan bo'lsa ham). Teg — `callId`.
 *   Ism faqat qulf ekrani "maxfiy matnni ko'rsatish"ga ruxsat bersa ko'rinadi (`VISIBILITY_PRIVATE`).
 * - To'liq ekran (`setFullScreenIntent` → [MainActivity]): ekran o'chiq yoki qulflangan bo'lsa
 *   ilova ochiladi, ekran yonadi va qulf ustida ko'rinadi — faqat jiringlash davomida
 *   ([armLockScreen] / [refreshLockScreen]); telefon ishlatilayotgan bo'lsa — tizim tepadan
 *   chiqadigan oynani ko'rsatadi. Android 14+ da ruxsat ([canFullScreen]) yo'q bo'lsa — tepadan
 *   chiqadigan oyna ([openFullScreenSettings]).
 * - "Javob" → `PendingIntent.getActivity` (12+ dagi "trampolin" taqiqi: Activity bevosita
 *   ochiladi) → Dart `answer`; "Rad etish" → receiver → Dart `decline`; bildirishnomani bosish
 *   yoki to'liq ekran → Dart `opened`. Hodisa argumentlari: `{callId, roomId, callType, kind}`.
 * - Ilova ko'rinib turganda bildirishnoma chiqmaydi (ilova ichidagi ekran ko'rsatadi): ilova
 *   ochilsa — olib tashlanadi (Dart `opened` oladi); hali jiringlayotgan qo'ng'iroqda ilova
 *   fonga o'tsa — qayta chiqadi (to'liq ekransiz: ekranni qayta yoqmaydi).
 * - Jiringlash tugaydi: Dart `cancel`/`stopAll`, tugmalar, muddat yoki Dart (engine) yo'qoladi
 *   ([reset]) — bildirishnoma, ohang va qulf ustida ko'rsatish birga yo'qoladi.
 * - Qabul qilingan qo'ng'iroq ([holdOverLock], 2026-11-21): qulf ustida ochilgan ilova qo'ng'iroq
 *   davomida ham qulf ustida qoladi — aks holda "Qabul qilish" bosilishi bilan ohang to'xtab,
 *   ilova qulf ortiga tushar, mikrofon xizmati (fondagi ilovaga ruxsat yo'q) boshlanmas va
 *   suhbatdosh ovozni eshitmasdi. Ushlab turish: Dart so'ragan va qo'ng'iroq ulanmoqda
 *   ([HOLD_CONNECT_MS]) yoki davom etmoqda ([CallForegroundService.current]). Qulf ustida
 *   turganini Dart biladi (`overLock` hodisasi) — ilova ma'lumotini emas, faqat qo'ng'iroqni
 *   ko'rsatadi; "Qulfni ochish" — [dismissKeyguard] (tizim qulfini ochish oynasi).
 *
 * Ism, qo'ng'iroq ID'si va boshqa ma'lumot log qilinmaydi.
 */
internal object IncomingCallNotifier {
    const val CHANNEL_ID = "calls_incoming"
    private const val NOTIFICATION_ID = 4220

    const val ACTION_OPEN = "uz.tezkorhimoya.tezkor_himoya_app.call.RING_OPEN"
    const val ACTION_ANSWER = "uz.tezkorhimoya.tezkor_himoya_app.call.RING_ANSWER"
    const val EXTRA_CALL_ID = "tezkor.call.id"

    /** Har qo'ng'iroqning o'z PendingIntent'i bo'lsin (Intent.filterEquals ma'lumotni solishtiradi). */
    private const val URI_SCHEME = "tezkor-call"

    /** Brend ko'ki (`AppColors.brandBlue`). */
    private const val BRAND_BLUE = 0xFF0055F0.toInt()

    /** Qabul qilingan qo'ng'iroq ulanguncha (xizmat boshlanguncha) qulf ustida turish chegarasi. */
    private const val HOLD_CONNECT_MS = 30_000L

    private const val DEFAULT_TIMEOUT_SEC = 60
    private const val MIN_TIMEOUT_SEC = 5
    private const val MAX_TIMEOUT_SEC = 120

    /** Muddat tugagach bildirishnoma olib tashlanishi uchun ozgina zaxira. */
    private const val EXPIRY_SLACK_MS = 500L

    // PendingIntent so'rov kodlari (vidjetlarniki 100–103, davom etayotgan qo'ng'iroqniki 200–202).
    private const val REQUEST_OPEN = 210
    private const val REQUEST_ANSWER = 211
    private const val REQUEST_DECLINE = 212
    private const val REQUEST_DISMISS = 213

    /** Tugmalar belgisiz (Android 7+ oddiy tugmada belgi chizmaydi). */
    private val NO_ICON: Icon? = null

    /** Jiringlayotganlar: callId → holat (ko'rsatilgan tartibda). */
    private val rings = LinkedHashMap<String, IncomingRing>()
    private val handler = Handler(Looper.getMainLooper())
    private val expire = Runnable { expireDue() }

    private var context: Context? = null

    /** Ilova ko'rinib turibdi (Activity STARTED) — [CallNotifyPlugin] hayot sikli bo'yicha. */
    private var foreground = false

    /** Jiringlash uchun qulf ustida ko'rsatilayotgan Activity. */
    private var lockedActivity: WeakReference<Activity>? = null

    /** Qabul qilingan qo'ng'iroq: ilova qulf ustida qolsin ([holdOverLock]). */
    private var holdCall = false
    private var holdSince = 0L
    private val holdCheck = Runnable { refreshLockScreen() }

    /** Dart'ga oxirgi yuborilgan "qulf ustida" holati. */
    private var overLockSent = false

    /** Foydalanuvchi telefon qulfini ochdi (ACTION_USER_PRESENT) — qulf ustida emas. */
    private var presentReceiver: BroadcastReceiver? = null

    /** Dart'ga hodisa (`answer` | `decline` | `opened`); null — Dart yo'q. */
    private var sink: ((String, Map<String, Any?>) -> Unit)? = null

    /** Bildirishnoma o'zi jiringlayapti — ilova ichidagi ohang jim turadi ([CallRinger]). */
    val isAlerting: Boolean get() = rings.values.any { it.posted }

    // ── Dart (engine) ───────────────────────────────────────────────────

    fun attach(context: Context, sink: (String, Map<String, Any?>) -> Unit) {
        this.context = context.applicationContext
        this.sink = sink
        // Oldingi jarayondan qolgan (endi hech kim javob bermaydigan) bildirishnomalar.
        if (rings.isEmpty()) cancelStale(context)
        ensureChannel(context)
    }

    /** Dart yo'qoldi: jiringlash ham tugaydi (eskirgan bildirishnoma va qulf ustida ilova qolmasin). */
    fun reset(context: Context) {
        sink = null
        foreground = false
        holdCall = false
        handler.removeCallbacks(holdCheck)
        cancelAll(context)
        releaseLockScreen()
    }

    // ── Dart → Android ──────────────────────────────────────────────────

    /**
     * Kiruvchi qo'ng'iroqni ro'yxatga oladi. Ilova fonda — darhol bildirishnoma (to'liq ekran
     * bilan), ko'rinib turgan bo'lsa — fonga o'tganda. Shu qo'ng'iroq qayta kelsa — matn
     * yangilanadi, qayta jiringlamaydi. false — ko'rsatib bo'lmaydi (bildirishnomalar o'chiq).
     */
    fun show(
        ctx: Context,
        callId: String,
        roomId: String,
        video: Boolean,
        kind: String,
        name: String,
        timeoutSec: Int?,
    ): Boolean {
        context = ctx.applicationContext
        ensureChannel(ctx)
        val timeout = (timeoutSec ?: DEFAULT_TIMEOUT_SEC).coerceIn(MIN_TIMEOUT_SEC, MAX_TIMEOUT_SEC)
        val known = rings[callId]
        val ring = known ?: IncomingRing(callId).also { rings[callId] = it }
        ring.roomId = roomId
        ring.video = video
        ring.kind = kind
        ring.name = name.ifBlank { ctx.getString(R.string.call_incoming_brand) }
        ring.expiresAt = SystemClock.elapsedRealtime() + timeout * 1000L
        scheduleExpiry()
        val shown = when {
            // Ilova ichidagi ekran ko'rsatadi; fonga o'tsa — bildirishnoma ([onForeground]).
            foreground -> true
            ring.dismissed -> true
            !notificationsEnabled(ctx) -> false
            // Yangi qo'ng'iroq — to'liq ekran bilan; ko'rsatilgani — o'sha ko'rinishda (qayta
            // jiringlamaydi); ilovada ochilgani — ekransiz.
            else -> post(ctx, ring, fullScreen = known == null || (ring.posted && ring.fullScreen))
        }
        if (!shown && known == null) {
            rings.remove(callId)
            scheduleExpiry()
        }
        CallRinger.refresh()
        return shown
    }

    /** Jiringlash tugadi (javob, rad, boshqa joyda hal bo'ldi, muddat). */
    fun cancel(ctx: Context, callId: String): Boolean {
        if (callId.isEmpty()) return false
        rings.remove(callId)
        cancelNotification(ctx, callId)
        scheduleExpiry()
        CallRinger.refresh()
        return true
    }

    fun cancelAll(ctx: Context) {
        val ids = rings.keys.toList()
        rings.clear()
        handler.removeCallbacks(expire)
        ids.forEach { cancelNotification(ctx, it) }
        cancelStale(ctx)
        CallRinger.refresh()
    }

    /** Android 14+ to'liq ekran ruxsati, bildirishnomalar va kanal yoqilgan. */
    fun canFullScreen(ctx: Context): Boolean {
        val manager = ctx.getSystemService(NotificationManager::class.java) ?: return false
        if (!manager.areNotificationsEnabled() || channelBlocked(ctx)) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return manager.canUseFullScreenIntent()
        return true
    }

    /**
     * Tegishli sozlama sahifasi: bildirishnomalar yoki kanal o'chiq bo'lsa — ilova
     * bildirishnomalari, Android 14+ da to'liq ekran ruxsati yo'q bo'lsa — uning sahifasi,
     * aks holda — "Kiruvchi qo'ng'iroqlar" kanali (ovoz, qulf ekrani).
     */
    fun openFullScreenSettings(starter: Context): Boolean {
        val ctx = starter.applicationContext
        ensureChannel(ctx)
        val manager = ctx.getSystemService(NotificationManager::class.java)
        val pkg = ctx.packageName
        val intent = when {
            manager == null || !manager.areNotificationsEnabled() || channelBlocked(ctx) -> appNotificationSettings(pkg)
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && !manager.canUseFullScreenIntent() ->
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$pkg"))
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O ->
                Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, pkg)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, CHANNEL_ID)
            else -> appNotificationSettings(pkg)
        }
        return open(starter, intent) ||
            open(starter, Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg")))
    }

    // ── Android → Dart ──────────────────────────────────────────────────

    /** Ilova ko'rindi yoki fonga o'tdi ([CallNotifyPlugin] hayot sikli). */
    fun onForeground(ctx: Context, visible: Boolean) {
        // Qaytganda: telefon qulfi shu orada ochilgan bo'lishi mumkin.
        if (visible) syncOverLock()
        if (foreground == visible) return
        foreground = visible
        if (visible) {
            // Ilova ochildi: jiringlayotgan qo'ng'iroqni ilova ichidagi ekran ko'rsatadi.
            for (ring in rings.values.toList()) {
                if (!ring.posted) continue
                ring.posted = false
                cancelNotification(ctx, ring.callId)
                opened(ring)
            }
        } else if (notificationsEnabled(ctx)) {
            // Fonga o'tdi (uy tugmasi, ekran o'chdi) va hali jiringlayapti — bildirishnoma
            // (to'liq ekransiz: ekranni qayta yoqmaydi), ohangni u beradi.
            for (ring in rings.values.toList()) {
                if (!ring.posted && !ring.dismissed) post(ctx, ring, fullScreen = false)
            }
        }
        CallRinger.refresh()
    }

    /** "Rad etish" ([IncomingCallActionReceiver]). Dart yo'q bo'lsa — faqat olib tashlanadi. */
    fun onDecline(ctx: Context, callId: String) {
        val ring = rings.remove(callId)
        cancelNotification(ctx, callId)
        scheduleExpiry()
        // Ohang darhol to'xtaydi (Dart `stopAll` ni kutmasdan).
        if (ring != null) CallRinger.silence()
        CallRinger.refresh()
        if (ring != null) send("decline", ring)
    }

    /** Bildirishnoma surib tashlandi: shu qo'ng'iroq ovozsiz (Dart'da jiringlash muddati davom etadi). */
    fun onDismiss(callId: String) {
        val ring = rings[callId] ?: return
        ring.posted = false
        ring.dismissed = true
        CallRinger.silence()
    }

    /**
     * Kiruvchi qo'ng'iroq Intent'i ([MainActivity] `onCreate`/`onNewIntent`): to'liq ekran yoki
     * bosish ([ACTION_OPEN]) — qulf ustida ko'rsatish va Dart `opened`; "Javob" ([ACTION_ANSWER]) —
     * Dart `answer`. Jiringlash allaqachon tugagan bo'lsa — faqat eskirgan bildirishnoma olib
     * tashlanadi (qulf ustida ilova ochilmaydi). true — qo'ng'iroq Intent'i edi.
     */
    fun handleIntent(activity: Activity, intent: Intent?): Boolean {
        if (intent == null || !isRingIntent(intent)) return false
        if (intent.getBooleanExtra(LaunchPlugin.EXTRA_HANDLED, false)) return true
        intent.putExtra(LaunchPlugin.EXTRA_HANDLED, true)
        val ctx = activity.applicationContext
        val callId = intent.getStringExtra(EXTRA_CALL_ID).orEmpty()
        val ring = rings[callId]
        if (ring == null) {
            if (callId.isNotEmpty()) cancelNotification(ctx, callId)
            return true
        }
        if (ring.posted) {
            ring.posted = false
            cancelNotification(ctx, callId)
        }
        // Ikkalasida ham ilova qulf ustida ko'rinadi (to'liq ekran yoki qulf ekranidagi
        // "Javob"); qabul qilinsa — qo'ng'iroq davomida ham ([holdOverLock]).
        armLockScreen(activity)
        if (intent.action == ACTION_ANSWER) {
            holdOverLock(true)
            CallRinger.silence()
            send("answer", ring)
        } else {
            opened(ring)
        }
        CallRinger.refresh()
        return true
    }

    fun isRingIntent(intent: Intent): Boolean = intent.action == ACTION_OPEN || intent.action == ACTION_ANSWER

    // ── Qulf ekrani ─────────────────────────────────────────────────────

    /** Jiringlash davomida ilova qulf ustida ko'rinadi va ekranni yoqadi. */
    private fun armLockScreen(activity: Activity) {
        lockedActivity = WeakReference(activity)
        setLockFlags(activity, true)
        watchUnlock(activity.applicationContext, true)
        syncOverLock()
    }

    /**
     * Qabul qilingan qo'ng'iroq (Dart `holdOverLock`, bildirishnomadagi "Javob"): ilova qulf
     * ustida qoladi — qo'ng'iroq ulanguncha ([HOLD_CONNECT_MS]) va davom etguncha
     * ([CallForegroundService.current]). false — qo'ng'iroq tugadi yoki qabul qilinmadi.
     */
    fun holdOverLock(on: Boolean): Boolean {
        handler.removeCallbacks(holdCheck)
        holdCall = on
        if (on) {
            holdSince = SystemClock.elapsedRealtime()
            handler.postDelayed(holdCheck, HOLD_CONNECT_MS + EXPIRY_SLACK_MS)
        }
        refreshLockScreen()
        return true
    }

    /** Ushlab turish hali kerakmi: so'ralgan va qo'ng'iroq ulanmoqda yoki davom etmoqda. */
    private fun holding(): Boolean {
        if (!holdCall) return false
        if (CallForegroundService.current != null) return true
        if (SystemClock.elapsedRealtime() - holdSince < HOLD_CONNECT_MS) return true
        holdCall = false
        return false
    }

    /** Jiringlash tugagach (hech qaysi qo'ng'iroq jiringlamayapti va qabul qilingani yo'q) — qulf yana ilovani yopadi. */
    fun refreshLockScreen() {
        if (rings.isNotEmpty() || CallRinger.active || holding()) return
        releaseLockScreen()
    }

    /** Activity yopildi. */
    fun forgetActivity(activity: Activity) {
        if (lockedActivity?.get() === activity) {
            lockedActivity = null
            syncOverLock()
        }
    }

    private fun releaseLockScreen() {
        val activity = lockedActivity?.get()
        lockedActivity = null
        if (activity != null) setLockFlags(activity, false)
        context?.let { watchUnlock(it, false) }
        syncOverLock()
    }

    /** Ilova hozir telefon qulfi ustida ko'rinmoqda (qulf ustida ochilgan va telefon hali qulfda). */
    fun isOverLock(): Boolean {
        val activity = lockedActivity?.get() ?: return false
        val keyguard = activity.getSystemService(KeyguardManager::class.java) ?: return false
        return keyguard.isKeyguardLocked
    }

    /** Holat o'zgarsa — Dart'ga `overLock {on}` (ilova ma'lumotini yopib, faqat qo'ng'iroqni ko'rsatadi). */
    fun syncOverLock() {
        val now = isOverLock()
        if (now == overLockSent) return
        overLockSent = now
        sink?.invoke("overLock", mapOf("on" to now))
    }

    /**
     * "Qulfni ochish": tizimning qulf ochish oynasi (PIN, barmoq izi). Ochilsa — ilova oddiy
     * holatga qaytadi (qulf ustida ko'rsatish olinadi); bekor qilinsa — qo'ng'iroq qulf ustida
     * qoladi. Android 8 dan past — ochilmaydi (qo'ng'iroq tugagach yoki uy tugmasi bilan).
     */
    fun dismissKeyguard(done: (Boolean) -> Unit) {
        val activity = lockedActivity?.get()
        if (activity == null || !isOverLock()) {
            done(true)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            done(false)
            return
        }
        val keyguard = activity.getSystemService(KeyguardManager::class.java)
        if (keyguard == null) {
            done(false)
            return
        }
        try {
            keyguard.requestDismissKeyguard(
                activity,
                object : KeyguardManager.KeyguardDismissCallback() {
                    override fun onDismissSucceeded() {
                        holdCall = false
                        handler.removeCallbacks(holdCheck)
                        releaseLockScreen()
                        done(true)
                    }

                    override fun onDismissCancelled() {
                        syncOverLock()
                        done(false)
                    }

                    override fun onDismissError() {
                        syncOverLock()
                        done(false)
                    }
                },
            )
        } catch (e: Exception) {
            done(false)
        }
    }

    /** Qulf ustida turganda telefon qulfi ochilishini kuzatadi (ACTION_USER_PRESENT). */
    private fun watchUnlock(ctx: Context, on: Boolean) {
        val current = presentReceiver
        if (on && current == null) {
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) = syncOverLock()
            }
            try {
                val filter = IntentFilter(Intent.ACTION_USER_PRESENT)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    ctx.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                } else {
                    ctx.registerReceiver(receiver, filter)
                }
                presentReceiver = receiver
            } catch (e: Exception) {
                // Kuzatilmaydi — holat ilova qaytganda yangilanadi.
            }
        } else if (!on && current != null) {
            presentReceiver = null
            try {
                ctx.unregisterReceiver(current)
            } catch (e: Exception) {
                // Ro'yxatda yo'q.
            }
        }
    }

    private fun setLockFlags(activity: Activity, on: Boolean) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                activity.setShowWhenLocked(on)
                activity.setTurnScreenOn(on)
            } else {
                @Suppress("DEPRECATION")
                val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
                if (on) activity.window.addFlags(flags) else activity.window.clearFlags(flags)
            }
        } catch (e: Exception) {
            // Activity yopilmoqda.
        }
    }

    // ── Bildirishnoma ───────────────────────────────────────────────────

    private fun opened(ring: IncomingRing) {
        if (ring.opened) return
        ring.opened = true
        send("opened", ring)
    }

    private fun send(method: String, ring: IncomingRing) {
        sink?.invoke(
            method,
            mapOf(
                "callId" to ring.callId,
                "roomId" to ring.roomId,
                "callType" to if (ring.video) "video" else "audio",
                "kind" to ring.kind,
            ),
        )
    }

    /** true — ko'rsatildi. CallStyle rad etilsa — oddiy ko'rinishda qayta urinadi. */
    private fun post(ctx: Context, ring: IncomingRing, fullScreen: Boolean): Boolean {
        val manager = ctx.getSystemService(NotificationManager::class.java) ?: return false
        val update = ring.posted
        val styles = if (fullScreen && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) listOf(true, false) else listOf(false)
        for (callStyle in styles) {
            try {
                manager.notify(ring.callId, NOTIFICATION_ID, build(ctx, ring, fullScreen, callStyle, update))
                ring.posted = true
                ring.fullScreen = fullScreen
                return true
            } catch (e: Exception) {
                // 12+: CallStyle talablari (to'liq ekran yoki old fon xizmati) — oddiy ko'rinishda.
            }
        }
        return false
    }

    private fun build(
        ctx: Context,
        ring: IncomingRing,
        fullScreen: Boolean,
        callStyle: Boolean,
        update: Boolean,
    ): Notification {
        ensureChannel(ctx)
        val open = activityIntent(ctx, ACTION_OPEN, ring.callId, REQUEST_OPEN)
        val answer = activityIntent(ctx, ACTION_ANSWER, ring.callId, REQUEST_ANSWER)
        val decline = broadcast(ctx, IncomingCallActionReceiver.ACTION_DECLINE, ring.callId, REQUEST_DECLINE)
        val dismiss = broadcast(ctx, IncomingCallActionReceiver.ACTION_DISMISS, ring.callId, REQUEST_DISMISS)
        val builder = newBuilder(ctx)
            .setSmallIcon(R.drawable.ic_call_ongoing)
            .setColor(BRAND_BLUE)
            .setContentTitle(ring.name)
            .setContentText(ctx.getString(textOf(ring)))
            .setCategory(Notification.CATEGORY_CALL)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(update)
            .setLocalOnly(true)
            .setShowWhen(false)
            .setContentIntent(open)
            .setDeleteIntent(dismiss)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(publicVersion(ctx, open))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder.setTimeoutAfter((ring.expiresAt - SystemClock.elapsedRealtime()).coerceAtLeast(1000L))
        } else {
            // Kanal yo'q: ohang, tebranish va muhimlik bildirishnomaning o'zida.
            @Suppress("DEPRECATION")
            builder.setPriority(Notification.PRIORITY_MAX)
                .setSound(Settings.System.DEFAULT_RINGTONE_URI, CallRinger.RING_AUDIO)
                .setVibrate(CallRinger.RING_PATTERN)
        }
        if (fullScreen) builder.setFullScreenIntent(open, true)
        if (callStyle && fullScreen && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Ism bilan bosh harfli rasmni va yashil/qizil tugmalarni tizim chizadi.
            val person = Person.Builder().setName(ring.name).setImportant(true).build()
            builder.setStyle(Notification.CallStyle.forIncomingCall(person, decline, answer).setIsVideo(ring.video))
        } else {
            builder.addAction(Notification.Action.Builder(NO_ICON, ctx.getString(R.string.call_incoming_decline), decline).build())
            builder.addAction(Notification.Action.Builder(NO_ICON, ctx.getString(R.string.call_incoming_answer), answer).build())
        }
        return builder.build().apply { flags = flags or Notification.FLAG_INSISTENT }
    }

    private fun textOf(ring: IncomingRing): Int = when {
        ring.kind == "meet" || ring.kind == "meeting" -> R.string.call_incoming_meeting
        ring.kind == "support" -> R.string.call_incoming_support
        ring.video -> R.string.call_incoming_video
        else -> R.string.call_incoming_audio
    }

    /** Qulf ekrani ("maxfiy matnni yashirish" yoqilgan bo'lsa) — ismsiz. */
    private fun publicVersion(ctx: Context, open: PendingIntent): Notification = newBuilder(ctx)
        .setSmallIcon(R.drawable.ic_call_ongoing)
        .setColor(BRAND_BLUE)
        .setContentTitle(ctx.getString(R.string.call_incoming_public))
        .setCategory(Notification.CATEGORY_CALL)
        .setContentIntent(open)
        .build()

    /** Ilovani o'sha vazifada ochadi (ikkinchi nusxa emas) — [MainActivity] `onNewIntent` oladi. */
    private fun activityIntent(ctx: Context, action: String, callId: String, requestCode: Int): PendingIntent {
        val intent = Intent(ctx, MainActivity::class.java)
            .setAction(action)
            .setData(Uri.fromParts(URI_SCHEME, callId, action))
            .putExtra(EXTRA_CALL_ID, callId)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(
            ctx,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    /** Tugma → [IncomingCallActionReceiver] (aniq komponent, eksport qilinmagan). */
    private fun broadcast(ctx: Context, action: String, callId: String, requestCode: Int): PendingIntent {
        val intent = Intent(ctx, IncomingCallActionReceiver::class.java)
            .setAction(action)
            .setData(Uri.fromParts(URI_SCHEME, callId, action))
            .putExtra(EXTRA_CALL_ID, callId)
        return PendingIntent.getBroadcast(
            ctx,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    @Suppress("DEPRECATION")
    private fun newBuilder(ctx: Context): Notification.Builder =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(ctx, CHANNEL_ID)
        } else {
            Notification.Builder(ctx)
        }

    /**
     * Kanal: muhim (tepadan chiqadi), telefonning qo'ng'iroq ohangi va tebranishi. Ohang va
     * tebranishni yaratilgandan keyin faqat foydalanuvchi o'zgartiradi; qayta yaratish nom va
     * izohni joriy qurilma tilida yangilaydi.
     */
    private fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = ctx.getSystemService(NotificationManager::class.java) ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            ctx.getString(R.string.call_incoming_channel),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = ctx.getString(R.string.call_incoming_channel_description)
            setSound(Settings.System.DEFAULT_RINGTONE_URI, CallRinger.RING_AUDIO)
            enableVibration(true)
            vibrationPattern = CallRinger.RING_PATTERN
            enableLights(true)
            lightColor = BRAND_BLUE
            setShowBadge(false)
            lockscreenVisibility = Notification.VISIBILITY_PRIVATE
        }
        try {
            manager.createNotificationChannel(channel)
        } catch (e: Exception) {
            // Kanal yaratilmadi — keyingi ko'rsatishda yana.
        }
    }

    private fun channelBlocked(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val channel = ctx.getSystemService(NotificationManager::class.java)?.getNotificationChannel(CHANNEL_ID)
        return channel != null && channel.importance == NotificationManager.IMPORTANCE_NONE
    }

    private fun notificationsEnabled(ctx: Context): Boolean {
        val manager = ctx.getSystemService(NotificationManager::class.java) ?: return false
        return manager.areNotificationsEnabled() && !channelBlocked(ctx)
    }

    private fun cancelNotification(ctx: Context, callId: String) {
        try {
            ctx.getSystemService(NotificationManager::class.java)?.cancel(callId, NOTIFICATION_ID)
        } catch (e: Exception) {
            // Bildirishnoma yo'q.
        }
    }

    /** Ro'yxatda yo'q (jarayon qayta ishga tushgan) kiruvchi qo'ng'iroq bildirishnomalari. */
    private fun cancelStale(ctx: Context) {
        try {
            val manager = ctx.getSystemService(NotificationManager::class.java) ?: return
            for (shown in manager.activeNotifications) {
                val tag = shown.tag
                if (shown.id == NOTIFICATION_ID && (tag == null || !rings.containsKey(tag))) manager.cancel(tag, shown.id)
            }
        } catch (e: Exception) {
            // Ro'yxatni o'qib bo'lmadi.
        }
    }

    private fun scheduleExpiry() {
        handler.removeCallbacks(expire)
        val next = rings.values.minOfOrNull { it.expiresAt } ?: return
        handler.postDelayed(expire, (next - SystemClock.elapsedRealtime()).coerceAtLeast(0L) + EXPIRY_SLACK_MS)
    }

    private fun expireDue() {
        val now = SystemClock.elapsedRealtime()
        val ctx = context
        for (id in rings.values.filter { it.expiresAt <= now }.map { it.callId }) {
            rings.remove(id)
            if (ctx != null) cancelNotification(ctx, id)
        }
        scheduleExpiry()
        CallRinger.refresh()
    }

    private fun appNotificationSettings(pkg: String): Intent =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, pkg)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg"))
        }

    private fun open(starter: Context, intent: Intent): Boolean = try {
        if (starter !is Activity) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        starter.startActivity(intent)
        true
    } catch (e: ActivityNotFoundException) {
        false
    } catch (e: SecurityException) {
        false
    }
}
