package uz.tezkorhimoya.tezkor_himoya_app

import android.app.ActivityManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfRenderer
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * PDF varaqlarini rasm qilib chizish — ilova ichidagi hujjat ko'ruvchisi uchun
 * (kanal `tezkor/pdf_pages`, Dart: `lib/core/widgets/doc_viewer/files/pdf_page_images.dart`).
 *
 * - `open {path}` → `{handle, pageCount, sizes: [w0, h0, w1, h1, …], memory}` (pt;
 *   `memory` — telefonning umumiy xotirasi, bayt: kam bo'lsa Dart kesh va rasm
 *   o'lchamini kichraytiradi).
 * - `render {handle, page, width}` → PNG: oq fonda, `width` piksel enida.
 * - `close {handle}`.
 *
 * Xatolar (kod): `encrypted` — parol bilan himoyalangan; `invalid` — PDF emas
 * yoki buzilgan; `closed` — hujjat yopilgan; `range` — bunday varaq yo'q;
 * `render` — chizib bo'lmadi (xotira).
 *
 * `PdfRenderer` oqimlararo xavfsiz emas va bir vaqtda faqat bitta varaq ochiq
 * bo'lishi mumkin — hamma ish bitta fon oqimida, ketma-ket; har varaq chizilgach
 * darhol yopiladi. Natija asosiy oqimda qaytadi. Hech narsa log qilinmaydi.
 */
class PdfPagesPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var executor: ExecutorService? = null

    /** Telefonning umumiy xotirasi (bayt); bilib bo'lmasa — 0. */
    private var totalMemory = 0L
    private val main = Handler(Looper.getMainLooper())

    /** Faqat [executor] oqimida o'qiladi va yoziladi. */
    private val documents = HashMap<Int, Document>()
    private var nextHandle = 1

    private class Document(val descriptor: ParcelFileDescriptor, val renderer: PdfRenderer) {
        fun close() {
            try {
                renderer.close()
            } catch (e: Exception) {
            }
            try {
                descriptor.close()
            } catch (e: Exception) {
            }
        }
    }

    private class Failure(val code: String) : Exception()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        totalMemory = try {
            val manager = binding.applicationContext.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            ActivityManager.MemoryInfo().also { manager.getMemoryInfo(it) }.totalMem
        } catch (e: Exception) {
            0L
        }
        executor = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        val worker = executor ?: return
        executor = null
        try {
            worker.execute {
                for (document in documents.values) document.close()
                documents.clear()
            }
        } catch (e: RejectedExecutionException) {
        }
        worker.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "open" -> {
                val path = call.argument<String>("path")
                if (path.isNullOrEmpty()) {
                    result.error("invalid", null, null)
                    return
                }
                run(result) { open(path) }
            }
            "render" -> {
                val handle = call.argument<Number>("handle")?.toInt()
                val page = call.argument<Number>("page")?.toInt()
                val width = call.argument<Number>("width")?.toInt()
                if (handle == null || page == null || width == null) {
                    result.error("range", null, null)
                    return
                }
                run(result) { render(handle, page, width) }
            }
            "close" -> {
                val handle = call.argument<Number>("handle")?.toInt() ?: 0
                run(result) {
                    documents.remove(handle)?.close()
                    null
                }
            }
            else -> result.notImplemented()
        }
    }

    /** Ishni fon oqimida bajaradi, natijani asosiy oqimda qaytaradi. */
    private fun run(result: MethodChannel.Result, work: () -> Any?) {
        val worker = executor
        if (worker == null) {
            result.error("closed", null, null)
            return
        }
        try {
            worker.execute {
                var value: Any? = null
                var code: String? = null
                try {
                    value = work()
                } catch (failure: Failure) {
                    code = failure.code
                } catch (e: OutOfMemoryError) {
                    code = "render"
                } catch (e: Exception) {
                    code = "render"
                }
                val error = code
                val reply = value
                main.post {
                    if (error != null) result.error(error, null, null) else result.success(reply)
                }
            }
        } catch (e: RejectedExecutionException) {
            result.error("closed", null, null)
        }
    }

    // ── Hujjat ────────────────────────────────────────────────────────

    private fun open(path: String): Map<String, Any> {
        val descriptor = try {
            ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY)
        } catch (e: Exception) {
            throw Failure("invalid")
        }
        val renderer = try {
            PdfRenderer(descriptor)
        } catch (e: SecurityException) {
            closeQuietly(descriptor)
            throw Failure("encrypted")
        } catch (e: IOException) {
            closeQuietly(descriptor)
            throw Failure("invalid")
        } catch (e: Exception) {
            closeQuietly(descriptor)
            throw Failure("invalid")
        }
        val count = renderer.pageCount
        if (count <= 0) {
            Document(descriptor, renderer).close()
            throw Failure("invalid")
        }
        // Varaq o'lchami uchun varaq ochilishi kerak: juda uzun hujjatda birinchi
        // MEASURED tasi o'lchanadi, qolganlari — oxirgi o'lchangan varaqniki.
        val sizes = DoubleArray(count * 2)
        var lastWidth = 595.28
        var lastHeight = 841.89
        for (index in 0 until count) {
            if (index < MEASURED) {
                try {
                    val page = renderer.openPage(index)
                    try {
                        if (page.width > 0 && page.height > 0) {
                            lastWidth = page.width.toDouble()
                            lastHeight = page.height.toDouble()
                        }
                    } finally {
                        page.close()
                    }
                } catch (e: Exception) {
                }
            }
            sizes[index * 2] = lastWidth
            sizes[index * 2 + 1] = lastHeight
        }
        val handle = nextHandle++
        documents[handle] = Document(descriptor, renderer)
        return mapOf("handle" to handle, "pageCount" to count, "sizes" to sizes, "memory" to totalMemory)
    }

    private fun render(handle: Int, index: Int, width: Int): ByteArray {
        val document = documents[handle] ?: throw Failure("closed")
        if (index < 0 || index >= document.renderer.pageCount) throw Failure("range")
        val page = document.renderer.openPage(index)
        try {
            if (page.width <= 0 || page.height <= 0) throw Failure("render")
            val pixelWidth = min(max(width, 16), 8192)
            val scale = pixelWidth.toFloat() / page.width
            val pixelHeight = max(1, (page.height * scale).roundToInt())
            val bitmap = Bitmap.createBitmap(pixelWidth, pixelHeight, Bitmap.Config.ARGB_8888)
            try {
                bitmap.eraseColor(Color.WHITE)
                val transform = Matrix().apply { setScale(scale, scale) }
                page.render(bitmap, null, transform, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                val out = ByteArrayOutputStream()
                if (!bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)) throw Failure("render")
                return out.toByteArray()
            } finally {
                bitmap.recycle()
            }
        } finally {
            page.close()
        }
    }

    private fun closeQuietly(descriptor: ParcelFileDescriptor) {
        try {
            descriptor.close()
        } catch (e: Exception) {
        }
    }

    private companion object {
        const val CHANNEL = "tezkor/pdf_pages"

        /** Shuncha varaq o'lchanadi (har biri ochilib yopiladi). */
        const val MEASURED = 150
    }
}
