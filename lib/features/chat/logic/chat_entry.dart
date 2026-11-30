import 'package:tezkor_himoya_app/core/transcripts/call_recording_tag.dart';

import '../data/models/secure_message.dart';
import 'picked_chat_file.dart';

/// Xona tasmasidagi bitta qator: xabar yoki qo'ng'iroq hodisasi qatori.
sealed class ChatEntry {
  const ChatEntry({required this.key, required this.at, required this.order});

  /// Barqaror kalit: xabar id'si yoki vaqtinchalik `tmp-...`.
  final String key;

  /// Tartib vaqti (UTC).
  final DateTime at;

  /// Qo'shilish tartibi (vaqti teng qatorlar uchun).
  final int order;
}

enum ChatSendState { sent, pending, failed }

/// Xabar (serverdan kelgan yoki hali yuborilayotgan).
final class MessageEntry extends ChatEntry {
  MessageEntry({
    required super.key,
    required this.message,
    required super.order,
    this.state = ChatSendState.sent,
    this.viaSocket = false,
    this.localFile,
    DateTime? at,
  }) : super(at: at ?? message.createdAt ?? DateTime.now().toUtc());

  final SecureMessage message;
  final ChatSendState state;

  /// Matn xona socketi orqali ketgan (socket xatosi faqat shularni to'xtatadi).
  final bool viaSocket;

  /// Qurilmadan tanlangan fayl (yuborilayotgan rasmni ko'rsatish va qayta
  /// yuborish uchun).
  final PickedChatFile? localFile;

  bool get isPending => state == ChatSendState.pending;
  bool get isFailed => state == ChatSendState.failed;

  /// Server id'si hali yo'q.
  bool get isLocal => key.startsWith(tmpPrefix);

  static const tmpPrefix = 'tmp-';

  MessageEntry copyWith({SecureMessage? message, ChatSendState? state, bool? viaSocket}) => MessageEntry(
    key: message?.id.isNotEmpty == true ? message!.id : key,
    message: message ?? this.message,
    order: order,
    state: state ?? this.state,
    viaSocket: viaSocket ?? this.viaSocket,
    localFile: localFile,
    at: message?.createdAt ?? at,
  );
}

enum CallLineKind { started, ended }

/// Xonadagi qo'ng'iroq qatori (faqat ekranda): socketdagi `call.*`
/// hodisalari va `GET .../calls` tarixidan. Bitta qo'ng'iroq — boshlanganda
/// [CallLineKind.started], tugagach [CallLineKind.ended] (ekran tugagan
/// qo'ng'iroqning boshlanish qatorini ko'rsatmaydi — bitta karta qoladi).
final class CallLineEntry extends ChatEntry {
  const CallLineEntry({
    required super.key,
    required super.at,
    required super.order,
    required this.kind,
    required this.video,
    this.callId = '',
    this.missed = false,
    this.outgoing = false,
    this.noAnswer = false,
    this.duration,
    this.recording = CallRecordingTag.none,
  });

  final CallLineKind kind;
  final bool video;

  /// Qo'ng'iroq ID ('' — noma'lum).
  final String callId;

  /// Menga kelgan va men qo'shilmasdan tugagan qo'ng'iroq ("Javobsiz qo'ng'iroq").
  final bool missed;

  /// O'zim boshlagan qo'ng'iroq (qator mening tomonimda).
  final bool outgoing;

  /// O'zim boshlagan, hech kim javob bermagan qo'ng'iroq.
  final bool noAnswer;

  /// Gaplashilgan vaqt (ma'lum bo'lsa).
  final Duration? duration;

  /// Yozuv (Tezkor Himoya'dagi bo'lsa — advokat matnga o'gira oladi).
  final CallRecordingTag recording;
}
