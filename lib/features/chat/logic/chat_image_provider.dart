import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/chat_repository.dart';

/// Chat rasmi kaliti: xona va xabar id'si.
typedef ChatFileKey = ({String roomId, String messageId});

/// Chat rasmining baytlari (Bearer bilan yuklanadi, oddiy havola emas).
/// Pufakcha ekrandan chiqsa ham 3 daqiqa xotirada turadi — qaytib
/// aylantirganda qayta yuklanmaydi.
final chatImageBytesProvider = FutureProvider.autoDispose.family<Uint8List, ChatFileKey>((ref, key) async {
  final file = await ref.watch(chatRepositoryProvider).download(key.roomId, key.messageId);
  final bytes = Uint8List.fromList(file.bytes);
  if (!ref.mounted) return bytes;
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(const Duration(minutes: 3), link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  return bytes;
});
