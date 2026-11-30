package uz.tezkorhimoya.tezkor_himoya_app.share

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

/**
 * Boshqa ilovadan kelgan fayllar (2026-11-26, egasi: "har qanaqa ilovadan hujjatlarni qabul qila olishi kerak"):
 * "Ulashish" (ACTION_SEND / SEND_MULTIPLE) va "…da ochish" (ACTION_VIEW, fayl turi bo'yicha). Har fayl ilovaning
 * kesh papkasiga nusxalanadi (`cache/incoming/<uuid>/<nom>`) — begona ilova ruxsati vaqtinchalik. Kanal:
 * `tezkor/incoming_files` (iOS — `IncomingFilesBridge`).
 *
 * Dart → Android: `take` → `[{path, name, size}]` (navbat bo'shaydi). Android → Dart: `incoming` — faqat signal.
 * Cheklov: bir martada ≤ 10 fayl, har biri ≤ 1 GB; `file://` qabul qilinmaydi (boshqa ilovaning ichki fayli).
 */
class IncomingFilesPlugin :
    FlutterPlugin,
    ActivityAware,
    PluginRegistry.NewIntentListener,
    MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var activity: ActivityPluginBinding? = null
    private var context: Context? = null
    private val pending = mutableListOf<Map<String, Any>>()
    private val io = Executors.newSingleThreadExecutor()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addOnNewIntentListener(this)
        handle(binding.activity.intent)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding
        binding.addOnNewIntentListener(this)
    }

    override fun onDetachedFromActivity() {
        activity?.removeOnNewIntentListener(this)
        activity = null
    }

    override fun onNewIntent(intent: Intent): Boolean = handle(intent)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "take" -> synchronized(pending) {
                result.success(ArrayList(pending))
                pending.clear()
            }
            else -> result.notImplemented()
        }
    }

    private fun handle(intent: Intent?): Boolean {
        if (intent == null || intent.getBooleanExtra(EXTRA_HANDLED, false)) return false
        val uris = urisOf(intent)
        if (uris.isEmpty()) return false
        intent.putExtra(EXTRA_HANDLED, true)
        val ctx = context ?: return false
        val resolver = ctx.contentResolver
        io.execute {
            val out = mutableListOf<Map<String, Any>>()
            for (uri in uris.take(MAX_FILES)) {
                copy(ctx, resolver, uri)?.let { out.add(it) }
            }
            if (out.isEmpty()) return@execute
            synchronized(pending) { pending.addAll(out) }
            activity?.activity?.runOnUiThread { channel?.invokeMethod("incoming", null) }
        }
        return true
    }

    @Suppress("DEPRECATION")
    private fun urisOf(intent: Intent): List<Uri> {
        val out = mutableListOf<Uri>()
        when (intent.action) {
            Intent.ACTION_SEND -> {
                val u = if (Build.VERSION.SDK_INT >= 33) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
                }
                if (u != null) out.add(u)
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                val list = if (Build.VERSION.SDK_INT >= 33) {
                    intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
                }
                list?.let { out.addAll(it) }
            }
            Intent.ACTION_VIEW -> intent.data?.let { if (it.scheme == ContentResolver.SCHEME_CONTENT) out.add(it) }
        }
        return out.filter { it.scheme == ContentResolver.SCHEME_CONTENT }
    }

    private fun copy(ctx: Context, resolver: ContentResolver, uri: Uri): Map<String, Any>? = try {
        var name = "document"
        var size = -1L
        resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                c.getString(0)?.let { name = it }
                if (!c.isNull(1)) size = c.getLong(1)
            }
        }
        if (size > MAX_BYTES) {
            null
        } else {
            val safe = name.replace(Regex("[\\\\/:*?\"<>|\\u0000-\\u001f]"), "_").take(120).ifBlank { "document" }
            val dir = File(ctx.cacheDir, "incoming/${UUID.randomUUID()}").apply { mkdirs() }
            val file = File(dir, safe)
            resolver.openInputStream(uri)?.use { input -> file.outputStream().use { input.copyTo(it) } }
            if (!file.exists() || file.length() == 0L) null else mapOf("path" to file.path, "name" to safe, "size" to file.length())
        }
    } catch (_: Exception) {
        null
    }

    companion object {
        const val CHANNEL = "tezkor/incoming_files"
        const val EXTRA_HANDLED = "tezkor.incoming_handled"
        private const val MAX_FILES = 10
        private const val MAX_BYTES = 1024L * 1024 * 1024
    }
}
