/// AI bo'limi doimiylari.
abstract final class AiLimits {
  /// Mehmon (ro'yxatdan o'tmagan) shu qurilmada bera oladigan savollar soni
  /// (foydalanuvchi qarori, 2026-11-13). Server o'z limitini alohida
  /// tekshiradi (429 `guest_*_limit_exceeded`).
  static const guestQuestions = 2;

  /// Hali yaratilmagan chat uchun yo'l parametri. Chat birinchi savolda
  /// yaratiladi (`POST /clients/{clientId}/chats`).
  static const draftChatId = 'new';

  /// Yangi chat nomi — birinchi savolning boshidagi 48 belgi (web bilan bir xil).
  static const titleLength = 48;

  /// Shundan keyin "murakkab savol uzoqroq davom etadi" eslatmasi (soniya).
  static const slowAfterSec = 60;
}
