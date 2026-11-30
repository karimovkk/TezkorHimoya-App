package uz.tezkorhimoya.tezkor_himoya_app.applock

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import androidx.biometric.BiometricPrompt
import androidx.fragment.app.FragmentActivity
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.util.concurrent.Executor
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

/**
 * Ilova qulfining native qismi (kanal `tezkor/app_lock`, Dart:
 * `lib/core/security/lock_native_bridge.dart`).
 *
 * - `setArmed` — qulf yoqilgan bo'lsa "So'nggi ilovalar" rasmi olinmaydi (Android 13+);
 * - `biometry` — qurilmadagi biometrik usullar (barmoq izi, yuz, iris);
 * - `enrollmentCapture` / `enrollmentCheck` / `enrollmentForget` — Keystore kaliti:
 *   biometrik ma'lumotlar o'zgarsa kalit yaroqsiz bo'ladi ("changed");
 * - `authenticate` / `authenticateCancel` — FAQAT kuchli (Class 3) biometrika
 *   qabul qilinadigan tizim oynasi (`local_auth` kuchsiz yuzni ham o'tkazadi).
 *   Qulfni ochishda (`bound`) oyna shu Keystore kaliti bilan bog'lanadi:
 *   muvaffaqiyat faqat kalit bilan shifrlash bajarilsa — begona barmoq izi yoki
 *   yuz qo'shilsa kalit yaroqsiz va oyna ochilmaydi ("changed");
 * - `openSettings` — telefonning biometrik sozlamalari.
 *
 * Har chaqiruv xatosiz: istisno — standart javob. Hech narsa log qilinmaydi.
 */
class AppLockPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activity: Activity? = null

    /** Ochiq biometrik oyna (bittadan ortiq emas) va uning javobi (bir marta). */
    private var prompt: BiometricPrompt? = null
    private var pending: ((String) -> Unit)? = null
    private val mainExecutor = Executor { Handler(Looper.getMainLooper()).post(it) }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    /** Oyna javobsiz qolmasin (Dart tomoni kutib qolardi). */
    private fun abandonPrompt() {
        prompt?.cancelAuthentication()
        prompt = null
        pending?.invoke("systemCanceled")
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        abandonPrompt()
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "setArmed" -> {
                    val armed = call.argument<Boolean>("armed") ?: false
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        activity?.setRecentsScreenshotEnabled(!armed)
                    }
                    result.success(null)
                }
                "reveal", "dismissPresented" -> result.success(null)
                "biometry" -> result.success(biometry())
                "enrollmentCapture" -> result.success(capture())
                "enrollmentCheck" -> result.success(check(call.argument<String>("token")))
                "enrollmentForget" -> {
                    forget()
                    result.success(null)
                }
                "openSettings" -> result.success(openSettings())
                // Javob oyna yopilganda (asinxron).
                "authenticate" -> authenticate(call, result)
                "authenticateCancel" -> {
                    abandonPrompt()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            // Xato matni (qurilma ma'lumoti) qaytarilmaydi — Dart standart qiymatni oladi.
            result.success(defaultFor(call.method))
        }
    }

    private fun defaultFor(method: String): Any? = when (method) {
        "enrollmentCheck" -> "unknown"
        "openSettings" -> false
        "authenticate" -> "error"
        else -> null
    }

    /**
     * Kuchli (Class 3) biometrika oynasi. `bound` — Keystore kaliti bilan
     * (qulfni ochish); aks holda kalitsiz (sozlamada yoqish — kalit keyin yaratiladi).
     * [result] bir marta chaqiriladi; xato matni qaytarilmaydi.
     */
    private fun authenticate(call: MethodCall, result: MethodChannel.Result) {
        val host = activity as? FragmentActivity
        if (host == null) {
            result.success("unavailable")
            return
        }
        if (prompt != null) {
            result.success("ignored")
            return
        }
        val bound = call.argument<Boolean>("bound") ?: true
        val cipher: Cipher? = if (bound) {
            val key = try {
                KeyStore.getInstance(KEYSTORE).apply { load(null) }.getKey(KEY_ALIAS, null) as? SecretKey
            } catch (e: Exception) {
                result.success("error")
                return
            }
            // Kalit yo'q (o'chirilgan) — biometrik holatni tekshirib bo'lmaydi.
            if (key == null) {
                result.success("changed")
                return
            }
            try {
                Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.ENCRYPT_MODE, key) }
            } catch (e: KeyPermanentlyInvalidatedException) {
                result.success("changed")
                return
            } catch (e: Exception) {
                result.success("error")
                return
            }
        } else {
            null
        }
        val negative = call.argument<String>("negative")?.takeIf { it.isNotBlank() } ?: host.getString(android.R.string.cancel)
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle(call.argument<String>("title")?.takeIf { it.isNotBlank() } ?: " ")
            .apply {
                call.argument<String>("subtitle")?.takeIf { it.isNotBlank() }?.let { setSubtitle(it) }
                call.argument<String>("description")?.takeIf { it.isNotBlank() }?.let { setDescription(it) }
            }
            .setNegativeButtonText(negative)
            .setAllowedAuthenticators(androidx.biometric.BiometricManager.Authenticators.BIOMETRIC_STRONG)
            .setConfirmationRequired(false)
            .build()
        var done = false
        fun finish(code: String) {
            if (done) return
            done = true
            prompt = null
            pending = null
            result.success(code)
        }
        pending = ::finish
        val callback = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) {
                if (cipher == null) {
                    finish("success")
                    return
                }
                // Kalit bilan amal bajarildi — demak, kalitga bog'langan (o'zgarmagan) biometrika.
                val ok = try {
                    val c = r.cryptoObject?.cipher
                    c != null && c.doFinal(ByteArray(16)).isNotEmpty()
                } catch (e: Exception) {
                    false
                }
                finish(if (ok) "success" else "error")
            }

            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                finish(errorOf(errorCode))
            }

            // Mos kelmadi — oyna ochiq qoladi (foydalanuvchi qayta urinadi).
            override fun onAuthenticationFailed() {}
        }
        try {
            val p = BiometricPrompt(host, mainExecutor, callback)
            prompt = p
            if (cipher != null) {
                p.authenticate(info, BiometricPrompt.CryptoObject(cipher))
            } else {
                p.authenticate(info)
            }
        } catch (e: Exception) {
            finish("error")
        }
    }

    private fun errorOf(code: Int): String = when (code) {
        BiometricPrompt.ERROR_USER_CANCELED, BiometricPrompt.ERROR_NEGATIVE_BUTTON -> "userCanceled"
        BiometricPrompt.ERROR_CANCELED, BiometricPrompt.ERROR_TIMEOUT -> "systemCanceled"
        BiometricPrompt.ERROR_LOCKOUT, BiometricPrompt.ERROR_LOCKOUT_PERMANENT -> "lockedOut"
        BiometricPrompt.ERROR_NO_BIOMETRICS -> "notEnrolled"
        BiometricPrompt.ERROR_HW_UNAVAILABLE,
        BiometricPrompt.ERROR_HW_NOT_PRESENT,
        BiometricPrompt.ERROR_NO_DEVICE_CREDENTIAL,
        BiometricPrompt.ERROR_SECURITY_UPDATE_REQUIRED -> "unavailable"
        else -> "error"
    }

    private fun biometry(): Map<String, Boolean> {
        val pm = context?.packageManager ?: return emptyMap()
        val q = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        return mapOf(
            "fingerprint" to pm.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT),
            "face" to (q && pm.hasSystemFeature(PackageManager.FEATURE_FACE)),
            "iris" to (q && pm.hasSystemFeature(PackageManager.FEATURE_IRIS)),
        )
    }

    /** Biometrikaga bog'langan kalit yaratiladi; belgi — "ks1". Yaratib bo'lmasa — null. */
    private fun capture(): String? = try {
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE)
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setUserAuthenticationRequired(true)
            .setInvalidatedByBiometricEnrollment(true)
            .apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
                }
            }
            .build()
        generator.init(spec)
        generator.generateKey()
        "ks1"
    } catch (e: Exception) {
        null
    }

    /** Kalit yo'q yoki yaroqsiz — "changed"; boshqa xato — "unknown". */
    private fun check(token: String?): String {
        if (token.isNullOrEmpty()) return "unknown"
        return try {
            val store = KeyStore.getInstance(KEYSTORE).apply { load(null) }
            val key = store.getKey(KEY_ALIAS, null) as? SecretKey ?: return "changed"
            Cipher.getInstance("AES/GCM/NoPadding").init(Cipher.ENCRYPT_MODE, key)
            "same"
        } catch (e: KeyPermanentlyInvalidatedException) {
            "changed"
        } catch (e: Exception) {
            "unknown"
        }
    }

    private fun forget() {
        try {
            KeyStore.getInstance(KEYSTORE).apply { load(null) }.deleteEntry(KEY_ALIAS)
        } catch (e: Exception) {
            // Kalit yo'q — o'chiradigan narsa yo'q.
        }
    }

    private fun openSettings(): Boolean {
        val host = activity ?: return false
        val intents = buildList {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                add(
                    Intent(Settings.ACTION_BIOMETRIC_ENROLL).putExtra(
                        Settings.EXTRA_BIOMETRIC_AUTHENTICATORS_ALLOWED,
                        BiometricManager.Authenticators.BIOMETRIC_STRONG,
                    ),
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                @Suppress("DEPRECATION")
                add(Intent(Settings.ACTION_FINGERPRINT_ENROLL))
            }
            add(Intent(Settings.ACTION_SECURITY_SETTINGS))
        }
        for (intent in intents) {
            try {
                host.startActivity(intent)
                return true
            } catch (e: ActivityNotFoundException) {
                continue
            } catch (e: SecurityException) {
                continue
            }
        }
        return false
    }

    private companion object {
        const val CHANNEL = "tezkor/app_lock"
        const val KEYSTORE = "AndroidKeyStore"
        const val KEY_ALIAS = "tezkor_app_lock_bio"
    }
}
