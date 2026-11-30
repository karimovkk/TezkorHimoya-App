# Tezkor Himoya — release (R8) uchun qo'shimcha qoidalar.
# Flutter Gradle plagini bu faylni release'ga o'zi qo'shadi (android/app/proguard-rules.pro
# bo'lsa); kutubxonalarning o'z qoidalari (flutter_webrtc — org.webrtc.**, Play xizmatlari va
# h.k.) AAR ichidan keladi, bu yerda faqat ular yetmagan joy.

# ML Kit (hujjat skaneri — docscan/DocScannerPlugin.kt): MlKitInitProvider manifestdagi
# `com.google.firebase.components:<klass>` registrarlarini nomi bo'yicha reflection bilan
# yaratadi (getDeclaredConstructor().newInstance()). firebase-components 16.1.0 qoidasi faqat
# klassni saqlaydi, R8 full mode (AGP 8+) esa standart konstruktorni olib tashlaydi —
# ishga tushishda "Could not instantiate com.google.mlkit.common.internal.CommonComponentRegistrar",
# SharedPrefManager va boshqa ML Kit komponentlari ro'yxatga olinmaydi va release'da skaner
# umuman ochilmaydi: GmsDocumentScanning.getClient() NullPointerException beradi (plagin uni
# `scan` xatosi qilib qaytaradi). Debug'da R8 yo'q — u yerda ishlaydi.
# Firebase'ning keyingi versiyalaridagi qoida bilan bir xil.
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}
