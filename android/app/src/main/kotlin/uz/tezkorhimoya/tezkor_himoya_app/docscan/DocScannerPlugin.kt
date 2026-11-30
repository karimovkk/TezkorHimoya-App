package uz.tezkorhimoya.tezkor_himoya_app.docscan

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentSender
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.mlkit.common.MlKitException
import com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions
import com.google.mlkit.vision.documentscanner.GmsDocumentScanning
import com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.Locale
import java.util.UUID
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Hujjatni skanerlash — Google ML Kit Document Scanner (kanal `tezkor/doc_scanner`,
 * Dart: `lib/core/doc_requests/doc_scanner.dart`).
 *
 * - `isAvailable` → Boolean: Google Play xizmatlari bor (`GoogleApiAvailability` — SUCCESS).
 * - `scan {maxPages}` → `{path, pages}` (bitta PDF: `cacheDir/doc_scans/<uuid>/scan.pdf`)
 *   yoki null (bekor qilindi). "Mijozdan hujjat so'rash" (2026-11-21) — o'zgarmagan:
 *   galereyadan olish o'chiq.
 * - `scanPages {maxPages, maxSide, quality}` → `{pages: [{path, width, height, bytes}], total}` —
 *   "Hujjatni skanerlash" (sarlavhadagi kamera, 2026-11-21): to'liq rejim (filtrlar, kesish,
 *   tozalash), galereyadan olish yoqilgan, JPEG; har varaq uzun tomoni ≤ `maxSide` (2500) px
 *   gacha kichraytirilib, EXIF burilishi qo'llanib, `quality` (80) bilan
 *   `cacheDir/scan_pages/<uuid>/page_NN.jpg` ga yoziladi (bittadan — xotira). Skaner yopilishi
 *   bilan Dart'ga `captured {pages, total}` yuboriladi (ilova ko'rib chiqish sahifasini
 *   darhol ochadi), keyin javob.
 * - `recognizeText {path, turns}` → `{text}` (2026-11-24, skanerdagi "Matn"): sahifadagi yozuv —
 *   ML Kit Text Recognition (lotin yozuvi, Play xizmatlari modeli, telefonning o'zida). Rasm
 *   ≤ 3000 px gacha kichraytirib ochiladi, EXIF va [turns] (soat yo'nalishida chorak burilishlar)
 *   hisobga olinadi; satrlar o'qish tartibida. Xatolar: `read` (rasm ochilmadi), `model` (model hali
 *   yuklanmagan — internet kerak), `ocr`. Matn saqlanmaydi va log qilinmaydi.
 * - `openSettings` → Boolean: ilovaning tizim sozlamalari.
 *
 * Skaner Play xizmatlarining o'z oynasida ishlaydi: chetlarni topadi va to'g'rilaydi, KAMERA
 * ruxsati kerak emas. Birinchi ochilishda modul yuklanishi mumkin. Xatolar (kod): `busy`,
 * `unavailable` (Play xizmatlari yo'q yoki telefon mos emas — ML Kit `UNSUPPORTED`),
 * `network` (modulni yuklab bo'lmadi — internet yo'q), `no_window`, `scan`, `write`.
 * ML Kit natija fayllari (pasport skani bo'lishi mumkin) nusxa olingach yoki natija
 * egasiz qolganda (faoliyat qayta yaratilgan) keshdan o'chiriladi. Hech narsa log qilinmaydi.
 *
 * Ro'yxatdan o'tkazish — `MainActivity.configureFlutterEngine`:
 * `flutterEngine.plugins.add(DocScannerPlugin())` (MainActivity — `FlutterFragmentActivity`).
 */
class DocScannerPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener {
    private var channel: MethodChannel? = null
    private var appContext: Context? = null
    private var binding: ActivityPluginBinding? = null
    private var pending: MethodChannel.Result? = null
    private var pendingPages = false
    private var pageSide = PAGE_SIDE
    private var pageQuality = PAGE_QUALITY
    private var io: ExecutorService? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(b: FlutterPlugin.FlutterPluginBinding) {
        appContext = b.applicationContext
        io = Executors.newSingleThreadExecutor()
        channel = MethodChannel(b.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(b: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        appContext = null
        io?.shutdown()
        io = null
    }

    override fun onAttachedToActivity(b: ActivityPluginBinding) {
        binding = b
        b.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = detach()

    override fun onReattachedToActivityForConfigChanges(b: ActivityPluginBinding) = onAttachedToActivity(b)

    override fun onDetachedFromActivity() {
        detach()
        // Faoliyat yopildi — kutayotgan javob bekor bo'ldi deb qaytadi.
        finish(null)
    }

    private fun detach() {
        binding?.removeActivityResultListener(this)
        binding = null
    }

    private fun available(): Boolean {
        val ctx = appContext ?: return false
        return try {
            GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(ctx) == ConnectionResult.SUCCESS
        } catch (e: Exception) {
            false
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(available())
            "scan" -> scan(call, result, pages = false)
            "scanPages" -> scan(call, result, pages = true)
            "recognizeText" -> recognizeText(call, result)
            "openSettings" -> result.success(openSettings())
            else -> result.notImplemented()
        }
    }

    private fun scan(call: MethodCall, result: MethodChannel.Result, pages: Boolean) {
        if (!available()) return result.error("unavailable", null, null)
        if (pending != null) return result.error("busy", null, null)
        val activity = binding?.activity ?: return result.error("no_window", null, null)
        val maxPages = (call.argument<Int>("maxPages") ?: if (pages) 30 else 20).coerceIn(1, 50)
        val options = GmsDocumentScannerOptions.Builder()
            .setGalleryImportAllowed(pages)
            .setPageLimit(maxPages)
            .setResultFormats(
                if (pages) GmsDocumentScannerOptions.RESULT_FORMAT_JPEG else GmsDocumentScannerOptions.RESULT_FORMAT_PDF,
            )
            .setScannerMode(GmsDocumentScannerOptions.SCANNER_MODE_FULL)
            .build()
        pending = result
        pendingPages = pages
        pageSide = (call.argument<Number>("maxSide")?.toInt() ?: PAGE_SIDE).coerceIn(800, 4000)
        pageQuality = ((call.argument<Number>("quality")?.toDouble() ?: 0.8) * 100).roundToInt().coerceIn(30, 95)
        try {
            GmsDocumentScanning.getClient(options)
                .getStartScanIntent(activity)
                .addOnSuccessListener { sender ->
                    try {
                        activity.startIntentSenderForResult(sender, REQUEST_CODE, null, 0, 0, 0)
                    } catch (e: IntentSender.SendIntentException) {
                        fail("scan")
                    } catch (e: RuntimeException) {
                        fail("scan")
                    }
                }
                .addOnFailureListener { e -> fail(codeOf(e)) }
        } catch (e: RuntimeException) {
            fail("scan")
        }
    }

    /** ML Kit xatosi → kanal kodi. */
    private fun codeOf(e: Exception): String = when ((e as? MlKitException)?.errorCode) {
        MlKitException.UNSUPPORTED -> "unavailable"
        MlKitException.NETWORK_ISSUE -> "network"
        else -> "scan"
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val parsed = try {
            GmsDocumentScanningResult.fromActivityResultIntent(data)
        } catch (e: RuntimeException) {
            null
        }
        val ctx = appContext
        val worker = io
        // Faoliyat qayta yaratilgan (jarayon to'xtatilgan) — natija egasiz: fayllar keshda qolmasin.
        if (pending == null || resultCode != Activity.RESULT_OK || ctx == null || worker == null) {
            if (ctx != null) discardAll(ctx, parsed)
            if (pending != null) {
                if (resultCode != Activity.RESULT_OK) finish(null) else fail("scan")
            }
            return true
        }
        if (pendingPages) handlePages(ctx, worker, parsed) else handlePdf(ctx, worker, parsed)
        return true
    }

    private fun handlePdf(ctx: Context, worker: ExecutorService, parsed: GmsDocumentScanningResult?) {
        val pdf = parsed?.pdf
        if (pdf == null) {
            discardAll(ctx, parsed)
            fail("scan")
            return
        }
        val pages = pdf.pageCount
        val uri = pdf.uri
        try {
            worker.execute {
                val dir = File(ctx.cacheDir, "doc_scans/${UUID.randomUUID()}")
                try {
                    dir.mkdirs()
                    val out = File(dir, "scan.pdf")
                    val input = ctx.contentResolver.openInputStream(uri) ?: throw IOException()
                    input.use { src -> out.outputStream().use { dst -> src.copyTo(dst) } }
                    main.post { finish(mapOf("path" to out.absolutePath, "pages" to pages)) }
                } catch (e: Exception) {
                    dir.deleteRecursively()
                    main.post { fail("write") }
                } finally {
                    // ML Kit natijasi (pasport skani) ilova keshida qolmasin —
                    // nusxa olingach (yoki xatoda) asl fayl o'chiriladi.
                    discardAll(ctx, parsed)
                }
            }
        } catch (e: RuntimeException) {
            discardAll(ctx, parsed)
            fail("write")
        }
    }

    private fun handlePages(ctx: Context, worker: ExecutorService, parsed: GmsDocumentScanningResult?) {
        val uris = parsed?.pages?.mapNotNull { it.imageUri } ?: emptyList()
        if (uris.isEmpty()) {
            discardAll(ctx, parsed)
            finish(null)
            return
        }
        val side = pageSide
        val quality = pageQuality
        // Ilova ko'rib chiqish sahifasini darhol ochadi (varaqlar o'rnida skelet).
        channel?.invokeMethod("captured", mapOf("pages" to uris.size, "total" to uris.size))
        try {
            worker.execute {
                val dir = File(ctx.cacheDir, "scan_pages/${UUID.randomUUID()}")
                try {
                    if (!dir.mkdirs() && !dir.isDirectory) throw IOException()
                    val out = ArrayList<Map<String, Any>>(uris.size)
                    uris.forEachIndexed { i, uri ->
                        out.add(writePage(ctx, uri, File(dir, String.format(Locale.US, "page_%02d.jpg", i + 1)), side, quality))
                    }
                    main.post { finish(mapOf("pages" to out, "total" to uris.size)) }
                } catch (e: Exception) {
                    dir.deleteRecursively()
                    main.post { fail("write") }
                } catch (e: OutOfMemoryError) {
                    dir.deleteRecursively()
                    main.post { fail("write") }
                } finally {
                    discardAll(ctx, parsed)
                }
            }
        } catch (e: RuntimeException) {
            discardAll(ctx, parsed)
            fail("write")
        }
    }

    /**
     * Bitta varaq: o'lchami o'qiladi, kerakli darajada kichraytirib ochiladi (`inSampleSize`),
     * uzun tomoni ≤ [side] qilinadi va EXIF burilishi piksellarga qo'llanadi (JPEG "tik"
     * bo'ladi — Dart'dagi PDF yozuvchi EXIF'ni o'qimaydi), JPEG [quality] bilan yoziladi.
     */
    private fun writePage(ctx: Context, uri: Uri, file: File, side: Int, quality: Int): Map<String, Any> {
        val resolver = ctx.contentResolver
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        resolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) } ?: throw IOException()
        val w0 = bounds.outWidth
        val h0 = bounds.outHeight
        if (w0 <= 0 || h0 <= 0) throw IOException()
        val orientation = try {
            resolver.openInputStream(uri)?.use {
                ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
            } ?: ExifInterface.ORIENTATION_NORMAL
        } catch (e: Exception) {
            ExifInterface.ORIENTATION_NORMAL
        }
        var sample = 1
        while (max(w0, h0) / (sample * 2) >= side) sample *= 2
        val options = BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        var bitmap = resolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, options) }
            ?: throw IOException()
        try {
            val k = min(1f, side.toFloat() / max(bitmap.width, bitmap.height))
            val matrix = Matrix()
            if (k < 1f) matrix.postScale(k, k)
            applyOrientation(matrix, orientation)
            if (!matrix.isIdentity) {
                val next = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
                if (next !== bitmap) bitmap.recycle()
                bitmap = next
            }
            val tmp = File(file.path + ".tmp")
            FileOutputStream(tmp).use { if (!bitmap.compress(Bitmap.CompressFormat.JPEG, quality, it)) throw IOException() }
            if (!tmp.renameTo(file)) throw IOException()
            return mapOf("path" to file.absolutePath, "width" to bitmap.width, "height" to bitmap.height, "bytes" to file.length())
        } finally {
            bitmap.recycle()
        }
    }

    private fun applyOrientation(m: Matrix, orientation: Int) {
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> m.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> m.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> m.postRotate(270f)
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> m.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> m.postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                m.postRotate(90f)
                m.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                m.postRotate(-90f)
                m.postScale(-1f, 1f)
            }
        }
    }

    private fun recognizeText(call: MethodCall, result: MethodChannel.Result) {
        val ctx = appContext ?: return result.error("read", null, null)
        val worker = io ?: return result.error("read", null, null)
        val path = call.argument<String>("path")
        if (path.isNullOrEmpty()) return result.error("read", null, null)
        val turns = Math.floorMod(call.argument<Number>("turns")?.toInt() ?: 0, 4)
        try {
            worker.execute {
                val bitmap = try {
                    decodeForText(File(path))
                } catch (e: Exception) {
                    null
                } catch (e: OutOfMemoryError) {
                    null
                }
                if (bitmap == null) {
                    main.post { result.error("read", null, null) }
                    return@execute
                }
                val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                try {
                    recognizer.process(InputImage.fromBitmap(bitmap, turns * 90))
                        .addOnSuccessListener { text ->
                            val lines = text.textBlocks.joinToString("\n") { block ->
                                block.lines.joinToString("\n") { it.text.trim() }
                            }
                            main.post { result.success(mapOf("text" to lines.trim())) }
                        }
                        .addOnFailureListener { e ->
                            val code = if ((e as? MlKitException)?.errorCode == MlKitException.UNAVAILABLE) "model" else "ocr"
                            main.post { result.error(code, null, null) }
                        }
                        .addOnCompleteListener {
                            recognizer.close()
                            bitmap.recycle()
                        }
                } catch (e: RuntimeException) {
                    recognizer.close()
                    bitmap.recycle()
                    main.post { result.error("ocr", null, null) }
                }
            }
        } catch (e: RuntimeException) {
            result.error("ocr", null, null)
        }
    }

    /** Matn o'qish uchun rasm: ≤ [TEXT_SIDE] px, EXIF burilishi qo'llangan. */
    private fun decodeForText(file: File): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (max(bounds.outWidth, bounds.outHeight) / (sample * 2) >= TEXT_SIDE) sample *= 2
        val decoded = BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample })
            ?: return null
        val orientation = try {
            ExifInterface(file.path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        } catch (e: Exception) {
            ExifInterface.ORIENTATION_NORMAL
        }
        val matrix = Matrix()
        applyOrientation(matrix, orientation)
        if (matrix.isIdentity) return decoded
        val next = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
        if (next !== decoded) decoded.recycle()
        return next
    }

    private fun openSettings(): Boolean {
        val ctx: Context = binding?.activity ?: appContext ?: return false
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", ctx.packageName, null))
            if (ctx !is Activity) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    /** ML Kit natijasining hamma fayllari (PDF va varaq rasmlari). */
    private fun discardAll(ctx: Context, parsed: GmsDocumentScanningResult?) {
        if (parsed == null) return
        try {
            parsed.pdf?.uri?.let { discardSource(ctx, it) }
            parsed.pages?.forEach { page -> page.imageUri?.let { discardSource(ctx, it) } }
        } catch (e: RuntimeException) {
            // Kesh tizim tomonidan keyinroq tozalanadi.
        }
    }

    // ML Kit `file://` natijasini o'chiradi — faqat ilova keshi ichida bo'lsa
    // (boshqa joydagi yoki `content://` faylga tegilmaydi); bo'shab qolgan
    // papkasi ham. Ilovaning o'z nusxalariga (`doc_scans`, `scan_pages`) tegilmaydi.
    private fun discardSource(ctx: Context, uri: Uri) {
        if (uri.scheme != "file") return
        val path = uri.path ?: return
        try {
            val cache = ctx.cacheDir.canonicalFile
            val file = File(path).canonicalFile
            if (!file.path.startsWith(cache.path + File.separator)) return
            for (own in OWN_DIRS) {
                if (file.path.startsWith(File(cache, own).path + File.separator)) return
            }
            file.delete()
            val parent = file.parentFile
            if (parent != null && parent != cache && parent.list()?.isEmpty() == true) parent.delete()
        } catch (e: Exception) {
            // Kesh tizim tomonidan keyinroq tozalanadi.
        }
    }

    private fun finish(value: Any?) {
        val r = pending ?: return
        pending = null
        r.success(value)
    }

    private fun fail(code: String) {
        val r = pending ?: return
        pending = null
        r.error(code, null, null)
    }

    companion object {
        const val CHANNEL = "tezkor/doc_scanner"
        const val REQUEST_CODE = 0x7D05
        const val PAGE_SIDE = 2500
        const val PAGE_QUALITY = 80
        const val TEXT_SIDE = 3000
        private val OWN_DIRS = listOf("doc_scans", "scan_pages")
    }
}
