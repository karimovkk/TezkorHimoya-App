import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_rules.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_evidence.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_fields.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/backoff.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/license_flow_state.dart';

/// Guvohnoma oqimi (web `AdvocatePracticePanel`): fayl yuklanadi, dastur
/// o'qiyotganda holat so'raladi (1.5 s dan 15 s gacha oshib boradigan
/// kutish yoki `marketplace.advocate_license_evidence_analyzed` hodisasi),
/// takliflar faqat bo'sh maydonlarga yoziladi, keyin yuboriladi.
final licenseFlowProvider = NotifierProvider.autoDispose<LicenseFlowController, LicenseFlowState>(
  LicenseFlowController.new,
);

class LicenseFlowController extends Notifier<LicenseFlowState> {
  Timer? _poll;
  int _attempt = 0;

  @override
  LicenseFlowState build() {
    final events = ref.read(userSocketProvider).on('marketplace.advocate_license_evidence_analyzed').listen((e) {
      final id = str(e['evidence_id']);
      if (id.isNotEmpty && id == state.evidence?.id && state.reading) _schedule(Duration.zero);
    });
    ref.onDispose(() {
      events.cancel();
      _poll?.cancel();
    });
    return const LicenseFlowState();
  }

  /// Faylni tekshirib yuklaydi. Qoidaga mos kelmasa — `fileIssue`.
  Future<void> upload(UploadFile file, EvidenceRules? rules) async {
    if (state.uploading) return;
    final issue = rules?.issueOf(file);
    if (issue != null) {
      state = state.copyWith(fileIssue: issue, clearFileError: true);
      return;
    }
    _poll?.cancel();
    _attempt = 0;
    state = state.copyWith(
      uploading: true,
      progress: 0,
      fileIssue: '',
      clearFileError: true,
      clearEvidence: true,
      suggested: const {},
    );
    try {
      final ev = await ref
          .read(practiceRepositoryProvider)
          .uploadEvidence(
            file,
            onProgress: (p) {
              if (ref.mounted) state = state.copyWith(progress: p);
            },
          );
      if (!ref.mounted) return;
      state = state.copyWith(uploading: false, progress: 1);
      _apply(ev);
    } catch (e) {
      if (ref.mounted) state = state.copyWith(uploading: false, fileError: e);
    }
  }

  /// Foydalanuvchi maydonni o'zgartirdi — taklif belgisi olinadi.
  void setField(String key, String value) {
    if (state.fields.valueOf(key) == value) return;
    state = state.copyWith(fields: state.fields.withValue(key, value), suggested: {...state.suggested}..remove(key));
  }

  /// Tekshiruvga yuboradi. [sourceId] — qayta yuborishda oxirgi tekshiruv.
  /// Xato chaqiruvchiga tashlanadi; "dastur hali o'qiyapti" bo'lsa holat
  /// darhol qayta so'raladi.
  Future<void> submit({String? sourceId}) async {
    final ev = state.evidence;
    if (ev == null || state.submitting) return;
    state = state.copyWith(submitting: true);
    try {
      await ref.read(practiceRepositoryProvider).submit(state.fields, evidenceId: ev.id, sourceId: sourceId);
    } on ApiError catch (e) {
      if (e.errorCode == 'advocate_license_ai_analysis_pending' && ref.mounted) {
        state = state.copyWith(
          evidence: LicenseEvidence(
            id: ev.id,
            fileName: ev.fileName,
            state: LicenseEvidence.processing,
            suggested: ev.suggested,
          ),
        );
        _schedule(Duration.zero);
      }
      rethrow;
    } finally {
      if (ref.mounted) state = state.copyWith(submitting: false);
    }
  }

  /// Dastur takliflari faqat bo'sh maydonlarni to'ldiradi.
  void _apply(LicenseEvidence ev) {
    var fields = state.fields;
    final suggested = {...state.suggested};
    var changed = false;
    if (!ev.reading) {
      for (final key in LicenseFields.keys) {
        final v = ev.suggested.valueOf(key);
        if (v.isNotEmpty && fields.valueOf(key).trim().isEmpty) {
          fields = fields.withValue(key, v);
          suggested.add(key);
          changed = true;
        }
      }
    }
    state = state.copyWith(
      evidence: ev,
      fields: fields,
      suggested: suggested,
      revision: changed ? state.revision + 1 : state.revision,
    );
    if (ev.reading) {
      _schedule(_attempt == 0 ? const Duration(milliseconds: 1500) : backoff(_attempt, baseMs: 1500, capMs: 15000));
    } else {
      _poll?.cancel();
      _attempt = 0;
    }
  }

  void _schedule(Duration delay) {
    _poll?.cancel();
    _poll = Timer(delay, _tick);
  }

  Future<void> _tick() async {
    final id = state.evidence?.id;
    if (id == null || !state.reading) return;
    try {
      final ev = await ref.read(practiceRepositoryProvider).evidence(id);
      if (!ref.mounted || state.evidence?.id != id) return;
      _attempt++;
      _apply(ev);
    } catch (_) {
      if (!ref.mounted) return;
      _attempt++;
      _schedule(backoff(_attempt, baseMs: 3000, capMs: 30000));
    }
  }
}
