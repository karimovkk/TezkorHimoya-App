import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/paged.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'models/business_hours.dart';
import 'models/support_call_ring.dart';
import 'models/support_message.dart';
import 'models/support_message_chunk.dart';
import 'models/support_message_cursor.dart';
import 'models/support_message_page.dart';
import 'models/support_meta.dart';
import 'models/support_ticket.dart';
import 'support_api.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => SupportRepository(SupportApi(ref.watch(apiClientProvider))),
);

/// Yordam: JSON → modellar.
///
/// Web: `law/lib/services/support.ts` (`listMySupportTickets`, `pageOf`,
/// `loadLatestMessages`, `loadOlderMessages`, `sendSupportMessage`,
/// `reopenSupportTicket`, `createSupportTicket`, `loadSupportMeta`).
class SupportRepository {
  SupportRepository(this._api);

  final SupportApi _api;

  /// Bir so'rovdagi xabarlar (web `PAGE`).
  static const messagesPage = 50;

  // ── Murojaatlar ────────────────────────────────────────────────────

  /// Mening murojaatlarim. `has_more` bo'lsa u, aks holda `total`, u ham
  /// bo'lmasa — sahifa to'lganmi.
  Future<Page<SupportTicket>> tickets({int limit = 20, int offset = 0, String? status}) async {
    final raw = await _api.myTickets(limit: limit, offset: offset, status: status);
    final j = dict(raw);
    final items = mapList(listFrom(raw, const ['items', 'data', 'tickets', 'messages']), SupportTicket.fromJson);
    final start = max(0, intOrNull(j['offset']) ?? offset);
    final seen = start + items.length;
    final total = intOrNull(pick(j, const ['total', 'count', 'total_count']));
    final flag = j['has_more'];
    final more = flag is bool ? flag : (total != null ? seen < total : items.length >= limit);
    final hasMore = more && items.isNotEmpty;
    return Page(items: items, total: hasMore ? max(total ?? 0, seen + 1) : seen, offset: start);
  }

  /// `GET /support/tickets/{id}`.
  Future<SupportTicket> ticket(String id) async => SupportTicket.fromJson(dict(await _api.ticket(id)));

  /// Yangi murojaat. [subject] 255 belgigacha qisqartiriladi; matn
  /// `description` sifatida ham yuboriladi (web kabi).
  Future<SupportTicket> create({
    required String message,
    required String subject,
    required String category,
    required String priority,
    String source = 'support_page',
    Map<String, dynamic> context = const {},
  }) async {
    final text = message.trim();
    final raw = await _api.create({
      'subject': subject.length > 255 ? subject.substring(0, 255) : subject,
      'message': text,
      'description': text,
      'category': category,
      'priority': priority,
      'source': source,
      'context': context,
    });
    return SupportTicket.fromJson(dict(raw));
  }

  /// Yakunlangan suhbatni qayta ochish.
  Future<SupportTicket> reopen(String id, String reason) async =>
      SupportTicket.fromJson(dict(await _api.reopen(id, reason.trim())));

  /// Kategoriyalar va holatlar. Xato bo'lsa — zaxira ro'yxat (web
  /// `loadSupportMeta().catch(() => metaNow)`): forma baribir ishlaydi.
  Future<SupportMeta> meta() async {
    try {
      return SupportMeta.fromJson(await _api.meta());
    } catch (_) {
      return SupportMeta.fallback;
    }
  }

  // ── Xabarlar ───────────────────────────────────────────────────────

  /// Bitta sahifa. [clientUserId] — rol kelmagan xabarlar uchun egasi.
  Future<SupportMessagePage> messagePage(
    String id, {
    required SupportMessageOrder order,
    required int offset,
    required int limit,
    String clientUserId = '',
  }) async {
    final from = max(0, offset);
    final size = limit.clamp(1, SupportApi.pageMax);
    final raw = await _api.messages(id, order: order.name, limit: size, offset: from);
    final d = dict(raw);
    final ticket = d['ticket'] is Map ? SupportTicket.fromJson(dict(d['ticket'])) : null;
    final owner = clientUserId.isNotEmpty ? clientUserId : (ticket?.clientUserId ?? '');
    final list = listFrom(raw, const [
      'items',
      'data',
      'messages',
    ]).whereType<Map>().map((m) => SupportMessage.fromJson(dict(m), ticketId: id, clientUserId: owner)).toList();
    final total = intOrNull(d['total']);
    final flag = d['has_more'];
    final hasMore = flag is bool ? flag : (total != null ? from + list.length < total : list.length >= size);
    final ascending = list.length > 1 && _time(list.first) < _time(list.last);
    return SupportMessagePage(
      items: list.where((m) => m.isVisible).toList(),
      rawCount: list.length,
      total: total,
      hasMore: hasMore && list.isNotEmpty,
      ascending: ascending,
      ticket: ticket,
    );
  }

  /// Eng oxirgi xabarlar (web `loadLatestMessages`): avval `order=desc`.
  /// Server tartibni e'tiborsiz qoldirib o'sish tartibida bersa va `total`
  /// ma'lum bo'lsa, oxirgi oyna `order=asc&offset=total-limit` bilan olinadi.
  Future<SupportMessageChunk> latestMessages(String id, {int limit = messagesPage}) async {
    final size = limit.clamp(1, SupportApi.pageMax);
    final head = await messagePage(id, order: SupportMessageOrder.desc, offset: 0, limit: size);
    if (!head.ascending) {
      return SupportMessageChunk(
        items: sortSupportMessages(head.items),
        ticket: head.ticket,
        cursor: SupportMessageCursor(
          order: SupportMessageOrder.desc,
          loaded: head.rawCount,
          start: 0,
          hasOlder: head.hasMore,
        ),
      );
    }
    final total = head.total;
    if (head.hasMore && total != null && total > head.rawCount) {
      final start = max(0, total - size);
      final tail = await messagePage(
        id,
        order: SupportMessageOrder.asc,
        offset: start,
        limit: size,
        clientUserId: head.ticket?.clientUserId ?? '',
      );
      if (tail.rawCount > 0) {
        return SupportMessageChunk(
          items: sortSupportMessages(tail.items),
          ticket: tail.ticket ?? head.ticket,
          cursor: SupportMessageCursor(
            order: SupportMessageOrder.asc,
            loaded: start + tail.rawCount,
            start: start,
            hasOlder: start > 0,
          ),
        );
      }
    }
    return SupportMessageChunk(
      items: sortSupportMessages(head.items),
      ticket: head.ticket,
      cursor: SupportMessageCursor(order: SupportMessageOrder.asc, loaded: head.rawCount, start: 0, hasOlder: false),
    );
  }

  /// Ekrandagi oynadan eskiroq xabarlar (web `loadOlderMessages`).
  Future<SupportMessageChunk> olderMessages(
    String id,
    SupportMessageCursor cursor, {
    int limit = messagesPage,
    String clientUserId = '',
  }) async {
    if (!cursor.hasOlder) return SupportMessageChunk(items: const [], cursor: cursor.copyWith(hasOlder: false));
    final size = limit.clamp(1, SupportApi.pageMax);
    if (cursor.order == SupportMessageOrder.desc) {
      final page = await messagePage(
        id,
        order: SupportMessageOrder.desc,
        offset: cursor.loaded,
        limit: size,
        clientUserId: clientUserId,
      );
      return SupportMessageChunk(
        items: sortSupportMessages(page.items),
        ticket: page.ticket,
        cursor: cursor.copyWith(loaded: cursor.loaded + page.rawCount, hasOlder: page.hasMore && page.rawCount > 0),
      );
    }
    final from = max(0, cursor.start - size);
    final span = cursor.start - from;
    if (span <= 0) return SupportMessageChunk(items: const [], cursor: cursor.copyWith(hasOlder: false));
    final page = await messagePage(
      id,
      order: SupportMessageOrder.asc,
      offset: from,
      limit: span,
      clientUserId: clientUserId,
    );
    return SupportMessageChunk(
      items: sortSupportMessages(page.items),
      ticket: page.ticket,
      cursor: cursor.copyWith(start: from, hasOlder: from > 0),
    );
  }

  /// Matnli xabar yuborish. Javob xabarning o'zi yoki `{message: {...}}`.
  Future<SupportMessage> send(String id, String text, {String clientUserId = ''}) async {
    final d = dict(await _api.send(id, text.trim()));
    final wrapped = d['message'] is Map ? dict(d['message']) : null;
    return SupportMessage.fromJson(wrapped ?? d, ticketId: id, clientUserId: clientUserId);
  }

  // ── Fayllar ────────────────────────────────────────────────────────

  /// Operator faylining API yo'li — faqat backendning o'zidagi fayl (nisbiy
  /// yo'l yoki API manzili). Boshqa saytdagi havolaga token yuborilmaydi: null.
  static String? apiFilePath(String url) {
    final s = url.trim();
    if (s.isEmpty || s.startsWith('//')) return null;
    if (s.startsWith('/')) return s;
    final u = Uri.tryParse(s);
    final base = Uri.tryParse(Env.apiBase);
    if (u == null || base == null || !u.hasScheme) return null;
    if (u.scheme != 'https' || u.host.toLowerCase() != base.host.toLowerCase()) return null;
    return s;
  }

  /// Faylni Bearer bilan yuklab oladi ([apiFilePath] null bo'lmasa).
  Future<DownloadedFile> download(String path) => _api.download(path);

  static int _time(SupportMessage m) => m.createdAt?.millisecondsSinceEpoch ?? 0;

  // ── «Xato va takliflar» (web `FeedbackPage`) ───────────────────────

  /// Mening «Xato va takliflar» murojaatlarim: oxirgi 50 tadan `source`
  /// `feedback*` (yoki ish raqami `FB…`) bo'lganlari, server tartibida.
  Future<List<SupportTicket>> feedbackTickets() async =>
      (await tickets(limit: 50)).items.where((t) => t.isFeedback).toList();

  // ── Ish vaqti va operator qo'ng'irog'i ─────────────────────────────

  /// Qo'ng'iroq markazi ish vaqti. [now] — so'rov boshlangan qurilma vaqti.
  Future<BusinessHours> businessHours({DateTime? now}) async {
    final at = (now ?? DateTime.now()).toUtc();
    return BusinessHours.fromJson(await _api.businessHours(), fetchedAt: at);
  }

  /// Qo'ng'iroq holati va mening qatnashchi holatim ([meId]).
  Future<SupportCallCheck> callCheck(String roomId, String callId, String meId) async =>
      SupportCallCheck.fromJson(await _api.call(roomId, callId), meId);

  /// Operator qo'ng'irog'iga qo'shilish: join-token → [CallSession].
  Future<CallSession> joinCall(SupportCallRing ring, {required String title}) async {
    final creds = dict(await _api.joinToken(ring.roomId, ring.callId));
    return CallSession.fromJson({
      'call_type': ring.callType,
      ...creds,
      'id': ring.callId,
      'room_id': ring.roomId,
    }, title: title);
  }
}

/// Vaqt bo'yicha o'sish tartibi, teng bo'lsa id bo'yicha (web `byMessageTime`).
List<SupportMessage> sortSupportMessages(Iterable<SupportMessage> items) {
  int time(SupportMessage m) => m.createdAt?.millisecondsSinceEpoch ?? 0;
  return [...items]..sort((a, b) {
    final t = time(a).compareTo(time(b));
    return t != 0 ? t : a.id.compareTo(b.id);
  });
}
