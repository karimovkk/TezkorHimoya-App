package uz.tezkorhimoya.tezkor_himoya_app

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import uz.tezkorhimoya.tezkor_himoya_app.applock.AppLockPlugin
import uz.tezkorhimoya.tezkor_himoya_app.calls.CallDevicePlugin
import uz.tezkorhimoya.tezkor_himoya_app.calls.CallNotifyPlugin
import uz.tezkorhimoya.tezkor_himoya_app.calls.CallTonesPlugin
import uz.tezkorhimoya.tezkor_himoya_app.calls.IncomingCallNotifier
import uz.tezkorhimoya.tezkor_himoya_app.docscan.DocScannerPlugin
import uz.tezkorhimoya.tezkor_himoya_app.launch.LaunchPlugin
import uz.tezkorhimoya.tezkor_himoya_app.privacy.ScreenPrivacyPlugin
import uz.tezkorhimoya.tezkor_himoya_app.share.IncomingFilesPlugin
import uz.tezkorhimoya.tezkor_himoya_app.voicenote.VoiceNotePlugin

// Ilova qulfi: biometrik oyna (local_auth) FragmentActivity talab qiladi.
class MainActivity : FlutterFragmentActivity() {
    /**
     * Shu nusxa ortiqcha: vazifada ilova ustida boshqa oyna turganda (Custom
     * Tab, fayl tanlagich) tezkor menyu (`quick_actions`
     * Intent'ida CLEAR_TOP yo'q) yoki Assistant ilovaning ikkinchi nusxasini
     * ochadi. U so'rovni ildizdagi nusxaga uzatib, darhol yopiladi ([onCreate]).
     */
    private var forwarding = false

    override fun onCreate(savedInstanceState: Bundle?) {
        val launch: Intent? = this.intent
        if (launch != null && savedInstanceState == null && !isTaskRoot && isExternalOpen(launch)) {
            // Ildizdagi nusxa onNewIntent oladi (tezkor menyu plagini va
            // LaunchPlugin o'zi ishlaydi), ustidagi oyna yopiladi — vidjet
            // bosilgandagidek (LaunchIntents ham shu bayroqlar bilan).
            val forward = Intent(launch).setFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            forwarding = true
            super.onCreate(null)
            finish() // AVVAL: aks holda CLEAR_TOP shu (ustki) nusxaning o'zini topadi.
            startActivity(forward)
            return
        }
        // Tiklanish: "So'nggi ilovalar"dan qayta qurilgan vazifa yoki jarayon
        // o'lgandan keyin qaytish (savedInstanceState bor — tizim Activity'ni ASL
        // Intent bilan qayta yaratadi, ilova ichida qo'yilgan belgilar unda yo'q).
        // Eski ochish (vidjet, tezkor menyu, Assistant) qayta bajarilmasin;
        // tiklanishga sabab bo'lgan yangi bosish baribir onNewIntent orqali keladi.
        val restored = savedInstanceState != null ||
            (launch != null && (launch.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0)
        if (launch != null && restored) {
            launch.removeExtra(QUICK_ACTION_EXTRA)
            launch.putExtra(LaunchPlugin.EXTRA_HANDLED, true)
        }
        super.onCreate(savedInstanceState)
        // Kiruvchi qo'ng'iroq bildirishnomasidan ochildi (to'liq ekran, bosish yoki "Javob").
        IncomingCallNotifier.handleIntent(this, launch)
    }

    override fun onNewIntent(intent: Intent) {
        // Qo'ng'iroq: qulf ustida ko'rsatish onResume'dan oldin qo'yilsin (ekran yonganda ilova
        // qulf ortida qolmasin); keyin plaginlar (LaunchPlugin, tezkor menyu) o'z Intent'larini oladi.
        IncomingCallNotifier.handleIntent(this, intent)
        super.onNewIntent(intent)
    }

    override fun onDestroy() {
        IncomingCallNotifier.forgetActivity(this)
        super.onDestroy()
    }

    // Yopilayotgan ortiqcha nusxada Dart ishga tushmasin (ilovaning ikkinchi
    // nusxasi: sessiya, tarmoq so'rovlari, token yangilash). FlutterFragment o'zi
    // yaratgan engine'da Dart'ni darhol ishga tushiradi — shuning uchun unga bo'sh
    // engine beriladi: plaginsiz, Activity'ga ulanmagan; fragment yopilganda uni
    // o'zi yo'q qiladi.
    override fun provideFlutterEngine(context: Context): FlutterEngine? =
        if (forwarding) FlutterEngine(context.applicationContext, null, false) else super.provideFlutterEngine(context)

    override fun shouldAttachEngineToActivity(): Boolean = !forwarding && super.shouldAttachEngineToActivity()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        if (forwarding) return
        // super — GeneratedPluginRegistrant (barcha paketlar); keyin o'zimizniki.
        super.configureFlutterEngine(flutterEngine)
        // Vidjetlar va Google Assistant ochishlari — kanal `tezkor/launch`.
        flutterEngine.plugins.add(LaunchPlugin())
        // Ilova qulfi — kanal `tezkor/app_lock` (so'nggi ilovalar rasmi, biometrika, Keystore).
        flutterEngine.plugins.add(AppLockPlugin())
        // Hujjat namunasi: ekran rasmi va yozuvdan himoya (FLAG_SECURE) — kanal `tezkor/screen_privacy`.
        flutterEngine.plugins.add(ScreenPrivacyPlugin())
        // Hujjat ko'ruvchisi: PDF varaqlari asl ko'rinishda (PdfRenderer) — kanal `tezkor/pdf_pages`.
        flutterEngine.plugins.add(PdfPagesPlugin())
        // Mijozdan so'ralgan hujjatni skanerlash (ML Kit Document Scanner → PDF) — kanal `tezkor/doc_scanner`.
        flutterEngine.plugins.add(DocScannerPlugin())
        // Qo'ng'iroq: fonda va ekran o'chganda ovoz (old fon xizmati + bildirishnoma), ekran yoniq
        // (video), yaqinlik sensori (audio), Bluetooth/bildirishnoma ruxsatlari — kanal `tezkor/call_device`.
        flutterEngine.plugins.add(CallDevicePlugin())
        // Jiringlash (telefonning qo'ng'iroq ohangi), gudok, qisqa ohanglar, tebranish — kanal `tezkor/call_tones`.
        flutterEngine.plugins.add(CallTonesPlugin())
        // Ilova fonda: telefon qo'ng'irog'idek bildirishnoma va to'liq ekran — kanal `tezkor/call_notify`.
        flutterEngine.plugins.add(CallNotifyPlugin())
        // Chatdagi ovozli xabar: yozish (AAC .m4a, RECORD_AUDIO ish vaqtida) va tinglash (1–2×) —
        // kanal `tezkor/voice_note`.
        flutterEngine.plugins.add(VoiceNotePlugin())
        // Boshqa ilovadan kelgan fayllar ("Ulashish", "…da ochish") — kanal `tezkor/incoming_files`.
        flutterEngine.plugins.add(IncomingFilesPlugin())
    }

    /**
     * Tashqi ochish: tezkor menyu bandi, `tezkorhimoya://open?to=…` yoki kiruvchi qo'ng'iroq
     * bildirishnomasi (boshqa oyna ustida kelsa ham ikkinchi nusxa qolmaydi).
     */
    private fun isExternalOpen(intent: Intent): Boolean =
        intent.hasExtra(QUICK_ACTION_EXTRA) ||
            IncomingCallNotifier.isRingIntent(intent) ||
            (LaunchPlugin.SCHEME.equals(intent.data?.scheme, ignoreCase = true) &&
                LaunchPlugin.HOST.equals(intent.data?.host, ignoreCase = true))

    private companion object {
        /** `quick_actions_android` plaginining kaliti (`QuickActions.EXTRA_ACTION`). */
        const val QUICK_ACTION_EXTRA = "some unique action key"
    }
}
