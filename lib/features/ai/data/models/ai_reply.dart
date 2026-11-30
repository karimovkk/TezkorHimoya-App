import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_limit_status.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_message.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_source.dart';

/// `POST /clients/{clientId}/chats/{chatId}/messages` javobi. AI javobi
/// shu javobning o'zida keladi (stream yo'q).
///
/// - `assistant_message` (bo'lmasa top-level `content`);
/// - manbalar: `assistant_message.sources`, bo'sh bo'lsa top-level `sources`;
/// - shartnomalar: top-level `contracts` (web shuni ko'rsatadi), bo'sh bo'lsa
///   `assistant_message.contracts`;
/// - mehmon uchun `limit_status`.
///
/// Web manbasi: `law/lib/api.ts` (`postMessage`).
class AiReply {
  const AiReply({required this.assistant, this.limitStatus});

  /// Manba va shartnomalari birlashtirilgan AI xabari.
  final AiMessage assistant;
  final AiLimitStatus? limitStatus;

  List<AiSource> get sources => assistant.sources;
  List<AiContract> get contracts => assistant.contracts;

  factory AiReply.fromJson(Object? body) {
    final d = dict(body);
    final raw = d['assistant_message'] ?? <String, dynamic>{'role': 'assistant', 'content': d['content']};
    final message = AiMessage.fromJson(raw);
    final sources = message.sources.isNotEmpty ? message.sources : AiSource.listFrom(d['sources']);
    final top = AiContract.listFrom(d['contracts']);
    final contracts = top.isNotEmpty ? top : message.contracts;
    return AiReply(
      assistant: message.copyWith(sources: sources, contracts: contracts),
      limitStatus: AiLimitStatus.fromJson(d['limit_status']),
    );
  }
}
