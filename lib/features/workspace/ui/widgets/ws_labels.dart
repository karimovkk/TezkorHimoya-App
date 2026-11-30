import 'package:material_ui/material_ui.dart' show IconData;

import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart' show DocScanState;
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_folder.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/upload_queue.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';

/// Bo'lim yozuvlari va belgilari (bitta joyda — ro'yxat, oyna va sahifa bir xil).
abstract final class WsLabels {
  /// Eng yuqori daraja nomi: "Fayllar" yoki ish fayllarida "Ish fayllari".
  static String root(AppLocalizations l, String caseId) => caseId.isEmpty ? l.workspaceTitle : l.workspaceCaseTitle;

  /// Element belgisi: papka, rasm, hujjat; xavfli fayl — ogohlantirish.
  static IconData icon(WsItem item) {
    final file = item.file;
    if (file == null) return AppIcons.folder;
    if (file.scan == DocScanState.blocked) return AppIcons.warning;
    return switch (file.kind) {
      WorkspaceFileKind.pdf => AppIcons.filePdf,
      WorkspaceFileKind.word => AppIcons.fileDoc,
      WorkspaceFileKind.image => AppIcons.gallery,
      WorkspaceFileKind.audio => AppIcons.waveform,
      WorkspaceFileKind.video => AppIcons.video,
      WorkspaceFileKind.sheet || WorkspaceFileKind.other => AppIcons.file,
    };
  }

  /// Fayl hajmi til birliklari bilan ("1,9 MB", ruschada "1,9 МБ";
  /// inglizchada nuqta).
  static String size(AppLocalizations l, int bytes) => WorkspaceNames.size(
    bytes,
    units: l.workspaceSizeUnits.split('|'),
    decimal: l.localeName.startsWith('en') ? '.' : ',',
  );

  /// Joylashuv: "Fayllar › Sud ishlari › 2026".
  static String location(AppLocalizations l, String caseId, List<WorkspaceFolder> path) =>
      [root(l, caseId), for (final f in path) f.name].join(' › ');

  /// Yuklanmagan faylning sababi.
  static String uploadProblem(
    AppLocalizations l,
    UploadTask t,
    WorkspacePolicy policy,
    String Function(Object?) error,
  ) {
    final p = t.problem;
    if (p != null) {
      return switch (p) {
        WorkspacePickProblem.type => l.workspaceErrType,
        WorkspacePickProblem.tooBig => l.workspaceErrTooBig(policy.maxMbFor(t.file.ext)),
        WorkspacePickProblem.empty => l.workspaceErrEmpty,
        WorkspacePickProblem.caf => l.workspaceSttCaf,
      };
    }
    if (t.overQuota) return l.workspaceErrQuota;
    if (t.stopped) return l.workspaceErrStopped;
    final e = t.error;
    if (e is ApiError && e.status == 415) return t.file.ext == 'caf' ? l.workspaceSttCaf : l.workspaceErrType;
    return error(e);
  }
}
