package uz.tezkorhimoya.tezkor_himoya_app.calls

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Person
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import uz.tezkorhimoya.tezkor_himoya_app.MainActivity
import uz.tezkorhimoya.tezkor_himoya_app.R

/** Davom etayotgan qo'ng'iroq — bildirishnomaga kerakli hamma narsa (faqat asosiy oqimda). */
internal data class OngoingCall(
    /** Suhbatdosh ismi; bo'sh bo'lsa — umumiy "Qo'ng'iroq". Boshqa ma'lumot ko'rsatilmaydi. */
    val title: String,
    val video: Boolean,
    /** Suhbat boshlangan payt (epoch ms); null — hali boshlanmagan (taymer yo'q). */
    val startedAtMs: Long?,
    val muted: Boolean,
)

/**
 * Qo'ng'iroq davom etayotganda ilova fonda yoki ekran o'chiq bo'lsa ham mikrofon
 * (video qo'ng'iroqda kamera ham) ishlashi uchun old fon xizmati. Boshqaruvchisi —
 * [CallDevicePlugin] (kanal `tezkor/call_device`); xizmatning o'zi ovozga tegmaydi,
 * LiveKit o'z ishini qilaveradi.
 *
 * - Android 9+ fondagi ilovaga mikrofonni bermaydi; 11+ da faqat old fonda boshlangan
 *   `microphone`/`camera` turidagi xizmat bilan beradi. Shuning uchun xizmat FAQAT
 *   ilova ko'rinib turganda boshlanadi ([sync]); fonda so'ralsa — old fonga qaytganda.
 *   Turlar ruxsatga qarab: mikrofon ruxsati bo'lsa `microphone`, video va kamera
 *   ruxsati bo'lsa `camera` ham (Android 14+ ruxsatsiz turni rad etadi).
 *   `startService` + `startForeground` — `startForegroundService` emas: boshlab
 *   bo'lmasa 5 soniyalik "startForeground chaqirilmadi" yiqilishi yo'q.
 * - Doimiy bildirishnoma (kanal `calls_ongoing`, ovozsiz): suhbatdosh ismi, qo'ng'iroq
 *   turi, taymer (boshlangan paytdan), "Ovozni o'chirish/yoqish" va "Tugatish"
 *   ([CallActionReceiver] → Dart `action`). Android 12+ da `CallStyle.forOngoingCall`
 *   (holat qatorida yashil qo'ng'iroq chipi va taymer, qizil "Tugatish"ni tizim chizadi),
 *   pastida oddiy bildirishnoma. Bosilsa ilova ochiladi (o'sha vazifa, yangi nusxa emas).
 *   Qulf ekranida "maxfiy matnni yashirish" yoqilgan bo'lsa — ismsiz nusxa.
 * - Yangilash: Android 12+ da `notify` (fondan qayta `startForeground` taqiqlangan),
 *   pastida `startForeground` qayta (cheklov yo'q). Tur o'zgarishi (video yoqildi) —
 *   faqat old fonda.
 * - Ilova "So'nggi ilovalar"dan surib yopilsa yoki Dart (engine) yo'qolsa — xizmat
 *   to'xtaydi: qo'ng'iroq Dart bilan birga tugaydi, bildirishnoma qolib ketmaydi.
 *
 * Hech narsa log qilinmaydi (ism ham, vaqt ham).
 */
class CallForegroundService : Service() {
    /** Oxirgi `startForeground` turlari; null — hali old fon xizmati emas. */
    private var types: Int? = null
    private val handler = Handler(Looper.getMainLooper())
    private val endFallback = Runnable { finish(applicationContext) }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        running = this
        starting = false
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val call = current
        // Qo'ng'iroq bu orada tugagan yoki old fon xizmati bo'lib bo'lmadi (fonga o'tib
        // ulgurdi, ruxsat olib qo'yildi) — to'xtaydi; plagin old fonga qaytganda qayta boshlaydi.
        if (call == null || !promote(call)) {
            if (running === this) running = null // keyingi urinish yangi xizmat bilan
            stopSelf()
        }
        return START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Ilova surib yopildi: Activity va Dart (qo'ng'iroq) yo'qoladi — xizmat ham.
        finish(applicationContext)
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        handler.removeCallbacks(endFallback)
        if (running === this) running = null
        types = null
        try {
            stopForeground(Service.STOP_FOREGROUND_REMOVE)
        } catch (e: Exception) {
            // Old fon xizmati bo'lmagan — olib tashlanadigan bildirishnoma yo'q.
        }
        super.onDestroy()
    }

    /** Bildirishnoma bilan old fon xizmati bo'ladi yoki turini almashtiradi. false — bo'lmadi. */
    private fun promote(call: OngoingCall): Boolean {
        val wanted = typesFor(this, call)
        // Android 14+: turisiz old fon xizmati yo'q (mikrofon ham, kamera ham ruxsatsiz).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && wanted == 0) return types != null
        return try {
            val notification = CallNotification.build(this, call)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                startForeground(CallNotification.ID, notification, wanted)
            } else {
                // Android 10 va pastida — manifestdagi tur.
                startForeground(CallNotification.ID, notification)
            }
            types = wanted
            true
        } catch (e: Exception) {
            // 12+: fondan boshlash taqiqlangan; 14+: tur uchun ruxsat yo'q. Oldingi holat qoladi.
            types != null
        }
    }

    /** Bildirishnomani yangilaydi (ism, turi, taymer, mikrofon), turlarni o'zgartirmaydi. */
    private fun repost(call: OngoingCall) {
        val now = types ?: return // hali onStartCommand'da — u eng so'nggi holatni oladi
        try {
            val notification = CallNotification.build(this, call)
            when {
                // 12+: fondan qayta startForeground taqiqlanishi mumkin; notify o'sha old fon
                // bildirishnomasini yangilaydi (tizim FGS belgisini o'zi saqlaydi).
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.S ->
                    getSystemService(NotificationManager::class.java)?.notify(CallNotification.ID, notification)
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.R ->
                    startForeground(CallNotification.ID, notification, now)
                else -> startForeground(CallNotification.ID, notification)
            }
        } catch (e: Exception) {
            // Yangilanmadi — oldingi bildirishnoma qoladi.
        }
    }

    internal companion object {
        /** Joriy qo'ng'iroq; null — qo'ng'iroq yo'q. Faqat asosiy oqimda o'qiladi va yoziladi. */
        var current: OngoingCall? = null

        /** Ishlab turgan xizmat (bitta). */
        private var running: CallForegroundService? = null

        /** `startService` chaqirildi, xizmat hali yaratilmagan (ikkinchi marta chaqirilmaydi). */
        private var starting = false

        /** "Tugatish" bosilgach Dart shuncha vaqtda `stop` yubormasa — o'zimiz yopamiz. */
        private const val END_FALLBACK_MS = 8_000L

        /**
         * [current] ni xizmatga yetkazadi. [foreground] — ilova ko'rinib turibdi: xizmatni
         * faqat shunda boshlash va turini o'zgartirish mumkin. [refresh] — bildirishnoma
         * matni o'zgargan (start/update); hayot sikli va ruxsat javobida — faqat boshlash/tur.
         * true — xizmat ishlayapti yoki ishga tushirildi.
         */
        fun sync(context: Context, foreground: Boolean, refresh: Boolean): Boolean {
            val call = current ?: return false
            val service = running
            if (service == null) {
                if (starting) return true
                if (!foreground) return false
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && typesFor(context, call) == 0) {
                    return false // mikrofon ruxsati hali yo'q — javob kelgach qayta urinadi
                }
                return try {
                    starting = context.startService(Intent(context, CallForegroundService::class.java)) != null
                    starting
                } catch (e: Exception) {
                    // Fondan boshlash taqiqlangan (IllegalStateException) — old fonga qaytganda qayta.
                    false
                }
            }
            val now = service.types
            if (foreground && now != null && now != typesFor(context, call)) {
                service.promote(call)
            } else if (refresh) {
                service.repost(call)
            }
            return true
        }

        /** Qo'ng'iroq tugadi: xizmat to'xtaydi, bildirishnoma darhol yo'qoladi. */
        fun finish(context: Context) {
            current = null
            starting = false
            val service = running
            running = null
            if (service != null) {
                service.handler.removeCallbacks(service.endFallback)
                service.types = null
                try {
                    service.stopForeground(Service.STOP_FOREGROUND_REMOVE)
                } catch (e: Exception) {
                    // Old fon xizmati bo'lmagan.
                }
                service.stopSelf()
            }
            try {
                // Boshlanayotgan (hali yaratilmagan) xizmat ham bekor bo'lsin.
                context.stopService(Intent(context, CallForegroundService::class.java))
            } catch (e: Exception) {
                // Xizmat yo'q.
            }
            try {
                context.getSystemService(NotificationManager::class.java)?.cancel(CallNotification.ID)
            } catch (e: Exception) {
                // Bildirishnoma yo'q.
            }
        }

        /** Bildirishnomadagi "Tugatish": Dart qo'ng'iroqni yopib `stop` yuboradi; kelmasa — zaxira. */
        fun expectEnd(context: Context) {
            val service = running
            if (service == null) {
                finish(context)
                return
            }
            service.handler.removeCallbacks(service.endFallback)
            service.handler.postDelayed(service.endFallback, END_FALLBACK_MS)
        }

        /** Yangi qo'ng'iroq boshlandi — oldingi "Tugatish" zaxirasi bekor. */
        fun cancelExpectEnd() {
            val service = running ?: return
            service.handler.removeCallbacks(service.endFallback)
        }

        /** Ruxsatga qarab old fon xizmati turlari (Android 11+). */
        private fun typesFor(context: Context, call: OngoingCall): Int {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return 0
            var types = 0
            if (granted(context, Manifest.permission.RECORD_AUDIO)) {
                types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            }
            if (call.video && granted(context, Manifest.permission.CAMERA)) {
                types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
            }
            return types
        }

        private fun granted(context: Context, permission: String): Boolean =
            context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    }
}

/** Davom etayotgan qo'ng'iroq bildirishnomasi va kanali. */
private object CallNotification {
    const val CHANNEL_ID = "calls_ongoing"
    const val ID = 4210

    /** Brend ko'ki (`AppColors.brandBlue`) — kichik belgi va tugma urg'usi. */
    private const val BRAND_BLUE = 0xFF0055F0.toInt()

    /** Tugmalar belgisiz: Android 7+ oddiy tugmada belgi chizmaydi, 12+ da matnli tugma. */
    private val NO_ICON: Icon? = null

    // PendingIntent so'rov kodlari (vidjetlarniki 100–103).
    private const val REQUEST_OPEN = 200
    private const val REQUEST_MUTE = 201
    private const val REQUEST_END = 202

    fun build(context: Context, call: OngoingCall): Notification {
        ensureChannel(context)
        val title = call.title.ifBlank { context.getString(R.string.call_ongoing_fallback_title) }
        val kind = context.getString(if (call.video) R.string.call_ongoing_video else R.string.call_ongoing_audio)
        val text = if (call.muted) "$kind · ${context.getString(R.string.call_ongoing_muted)}" else kind
        // Soat farqi bo'lsa ham taymer manfiydan boshlanmasin.
        val started = call.startedAtMs?.coerceAtMost(System.currentTimeMillis())
        val builder = newBuilder(context)
            .setSmallIcon(R.drawable.ic_call_ongoing)
            .setColor(BRAND_BLUE)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(openApp(context))
            .setCategory(Notification.CATEGORY_CALL)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setLocalOnly(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(publicVersion(context, started))
        timer(builder, started)
        val muteLabel = context.getString(if (call.muted) R.string.call_ongoing_unmute else R.string.call_ongoing_mute)
        val mute = Notification.Action.Builder(NO_ICON, muteLabel, broadcast(context, CallActionReceiver.ACTION_MUTE, REQUEST_MUTE))
            .build()
        val end = broadcast(context, CallActionReceiver.ACTION_END, REQUEST_END)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Ism bilan bosh harfli rasmni tizim o'zi chizadi; "Tugatish" — tizimning qizil tugmasi.
            val person = Person.Builder().setName(title).setImportant(true).build()
            builder.setStyle(Notification.CallStyle.forOngoingCall(person, end).setIsVideo(call.video))
                .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
                .addAction(mute)
        } else {
            builder.addAction(mute)
                .addAction(Notification.Action.Builder(NO_ICON, context.getString(R.string.call_ongoing_end), end).build())
        }
        return builder.build()
    }

    /** Qulf ekrani uchun ismsiz nusxa ("maxfiy matnni yashirish" yoqilgan bo'lsa). */
    private fun publicVersion(context: Context, started: Long?): Notification {
        val builder = newBuilder(context)
            .setSmallIcon(R.drawable.ic_call_ongoing)
            .setColor(BRAND_BLUE)
            .setContentTitle(context.getString(R.string.call_ongoing_public))
            .setCategory(Notification.CATEGORY_CALL)
            .setOngoing(true)
        timer(builder, started)
        return builder.build()
    }

    /**
     * Taymer — suhbat boshlangan paytdan (tizim o'zi sanaydi, ilova uxlasa ham). Hali
     * boshlanmagan bo'lsa vaqt yo'q: `when = 0` — holat qatoridagi qo'ng'iroq chipida ham.
     */
    private fun timer(builder: Notification.Builder, started: Long?) {
        if (started != null) {
            builder.setWhen(started).setShowWhen(true).setUsesChronometer(true)
        } else {
            builder.setWhen(0).setShowWhen(false).setUsesChronometer(false)
        }
    }

    /** Ilovani o'sha vazifada ochadi (ikkinchi nusxa emas) — [MainActivity] onNewIntent oladi. */
    private fun openApp(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP,
        )
        return PendingIntent.getActivity(
            context,
            REQUEST_OPEN,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    /** Tugma → [CallActionReceiver] (aniq komponent, eksport qilinmagan). */
    private fun broadcast(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, CallActionReceiver::class.java).setAction(action)
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    @Suppress("DEPRECATION")
    private fun newBuilder(context: Context): Notification.Builder =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            Notification.Builder(context).setPriority(Notification.PRIORITY_LOW)
        }

    /** Ovozsiz kanal; qayta yaratish nom va izohni joriy qurilma tilida yangilaydi. */
    private fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            context.getString(R.string.call_ongoing_channel),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = context.getString(R.string.call_ongoing_channel_description)
            setShowBadge(false)
            setSound(null, null)
            enableVibration(false)
            enableLights(false)
            lockscreenVisibility = Notification.VISIBILITY_PRIVATE
        }
        manager.createNotificationChannel(channel)
    }
}
