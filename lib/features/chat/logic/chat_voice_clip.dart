import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_playback.dart';

import '../data/chat_repository.dart';
import 'chat_image_provider.dart' show ChatFileKey;

/// Chat ovozli xabarining pleerdagi kaliti (bir vaqtda bitta ovoz — ilova bo'yi).
String chatVoiceKey(String roomId, String messageId) => '${chatVoicePrefix(roomId)}$messageId';

/// Shu xonaning ovozlari (xona ekrani yopilganda to'xtatish uchun).
String chatVoicePrefix(String roomId) => 'chat:$roomId:';

/// Pleerdagi kalitdan xona id si (`chat:<xona>:<xabar>` → `<xona>`; chat ovozi emas — '').
String chatRoomOfVoice(String id) {
  if (!id.startsWith('chat:')) return '';
  final rest = id.substring(5);
  final i = rest.indexOf(':');
  return i <= 0 ? '' : rest.substring(0, i);
}

/// Format ishorasi: nomdan, bo'lmasa MIME turidan.
String chatVoiceHint(String fileName, String? contentType) {
  final byName = voiceHintOf(fileName);
  if (byName.isNotEmpty) return byName;
  final type = (contentType ?? '').toLowerCase();
  if (type.contains('webm')) return 'webm';
  if (type.contains('ogg') || type.contains('opus')) return 'ogg';
  if (type.contains('mp4') || type.contains('aac') || type.contains('m4a')) return 'm4a';
  if (type.contains('mpeg') || type.contains('mp3')) return 'mp3';
  if (type.contains('wav')) return 'wav';
  if (type.contains('caf')) return 'caf';
  return '';
}

/// Ovozli xabar ovozi: Bearer bilan yuklanadi (pufakcha ko'ringanda — web
/// kabi; ekranda chizilmagan xabarlar yuklanmaydi), iPhone'da WebM/Ogg →
/// CAF ([voicePlayableOnIos]), davomiyligi o'lchanadi. Baytlar faqat
/// xotirada ([voiceClipCacheProvider]): o'zim yuborgan xabar keshdan
/// ochiladi, qayta yuklanmaydi. Pufakcha ekrandan chiqsa 3 daqiqa turadi.
final chatVoiceClipProvider = FutureProvider.autoDispose.family<VoiceClip, ChatFileKey>((ref, key) async {
  final cache = ref.read(voiceClipCacheProvider);
  final cacheKey = chatVoiceKey(key.roomId, key.messageId);
  final cached = cache[cacheKey];
  if (cached != null) return cached;
  final file = await ref.watch(chatRepositoryProvider).download(key.roomId, key.messageId);
  final playable = await voicePlayableOnIos(file, fallbackName: 'voice.webm');
  final raw = playable.bytes;
  final bytes = raw is Uint8List ? raw : Uint8List.fromList(raw);
  final hint = chatVoiceHint(playable.fileName, playable.contentType);
  Duration? duration;
  try {
    duration = await ref.read(voiceNotePlatformProvider).probe(bytes, hint: hint);
  } on VoiceNoteException {
    duration = null;
  }
  final clip = VoiceClip(bytes: bytes, hint: hint, duration: duration);
  cache.put(cacheKey, clip);
  if (!ref.mounted) return clip;
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(const Duration(minutes: 3), link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  return clip;
});
