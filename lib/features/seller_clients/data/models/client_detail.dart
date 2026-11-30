import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_phone_gate.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_records.dart';

/// Mijoz kartasi — `GET /lawyers/me/clients/{id}`: shu advokat bilan
/// mijozning umumiy hamma narsasi (ishlar, buyurtmalar, maxfiy chatlar,
/// hujjatlar va tarix). Qo'lda qo'shilgan mijozda (`type:
/// manual`) — asosan karta va izoh.
///
/// Web: `getLawyerClientDetail` (`law/lib/services/backend.ts`).
@immutable
class ClientDetail {
  const ClientDetail({
    required this.id,
    required this.name,
    this.userId = '',
    this.publicId = '',
    this.manual = false,
    this.phone = '',
    this.gate = const ClientPhoneGate(visible: null, reason: ''),
    this.region = '',
    this.company = '',
    this.notes = '',
    this.situation = '',
    this.createdAt,
    this.hasConflict = false,
    this.cases = const [],
    this.orders = const [],
    this.chats = const [],
    this.documents = const [],
    this.timeline = const [],
  });

  final String id;

  /// Platforma mijozining foydalanuvchi id si (hujjat so'rash uchun); qo'lda
  /// qo'shilganda — ''.
  final String userId;

  /// Tezkor Himoya ID'si (`lexgo_id` / `public_id`); '' — server bermagan.
  final String publicId;
  final String name;

  /// Qo'lda qo'shilgan (o'z bazasi).
  final bool manual;

  /// Backend ruxsat bergan raqam (yashirin bo'lsa — '').
  final String phone;
  final ClientPhoneGate gate;

  /// Viloyat kaliti (`tashkent`) yoki matni.
  final String region;
  final String company;

  /// Advokatning izohi.
  final String notes;

  /// Holat tafsilotlari — alohida maydon (backend 2026-11-27); eski yozuvlarda `notes` ichida sarlavha bilan.
  final String situation;
  final DateTime? createdAt;

  /// Server aytgan bo'lsa — manfaatlar to'qnashuvi ehtimoli.
  final bool hasConflict;
  final List<ClientCase> cases;
  final List<ClientOrder> orders;
  final List<ClientChat> chats;
  final List<ClientDocument> documents;
  final List<ClientEvent> timeline;

  /// Hujjat so'rash mumkin (faqat platforma mijozi).
  bool get canRequestDocuments => !manual && userId.isNotEmpty;

  factory ClientDetail.fromJson(Map<String, dynamic> d) {
    final c = dict(d['client']);
    final gate = ClientPhoneGate.of([c, d], [d]);
    final manual = str(d['type']).trim().toLowerCase() == 'manual';
    final id = str(pick(c, const ['id']) ?? d['id']).trim();
    List<T> rows<T>(Object? v, T Function(Map<String, dynamic>) f, String Function(T) idOf) => [
      for (final x in mapList(v, f))
        if (idOf(x).isNotEmpty) x,
    ];
    return ClientDetail(
      id: id,
      userId: manual ? '' : str(pick(c, const ['user_id', 'client_user_id']) ?? id).trim(),
      publicId: str(pick(c, const ['lexgo_id', 'public_id']) ?? pick(d, const ['lexgo_id', 'public_id'])).trim(),
      name: personName(str(pick(c, const ['name', 'full_name']))),
      manual: manual,
      phone: gate.phoneOf([c['phone']]),
      gate: gate,
      region: str(c['region']).trim(),
      company: str(pick(c, const ['company', 'company_name'])).trim(),
      notes: str(pick(c, const ['notes', 'note'])).trim(),
      situation: str(c['situation']).trim(),
      createdAt: dateOf(pick(c, const ['created_at', 'createdAt'])),
      hasConflict: boolOf(pick(d, const ['has_conflict']) ?? c['has_conflict']),
      cases: rows(d['cases'], ClientCase.fromJson, (x) => x.id),
      orders: rows(d['orders'], ClientOrder.fromJson, (x) => x.id),
      chats: rows(d['chats'], ClientChat.fromJson, (x) => x.id),
      documents: rows(d['documents'], ClientDocument.fromJson, (x) => x.id),
      timeline: mapList(d['timeline'], ClientEvent.fromJson),
    );
  }
}
