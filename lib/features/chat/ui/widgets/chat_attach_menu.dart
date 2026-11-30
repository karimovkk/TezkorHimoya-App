import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart' show DocScanException, DocScanner;
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_permission_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

import '../../logic/chat_upload_rules.dart';
import '../../logic/picked_chat_file.dart';
import 'chat_attach_sheet.dart';
import 'chat_notice_text.dart';

/// 📎 natijasi: navbatga qo'shiladigan fayllar; [send] — darhol yuboriladi (galereyadan «Yuborish · N», Telegram'dagidek),
/// aks holda navbatda qoladi (izoh yozib yuborish mumkin).
typedef ChatAttachPicked = ({List<PickedChatFile> files, bool send});

const ChatAttachPicked _none = (files: <PickedChatFile>[], send: false);

/// Kamera xatosi: [code] — `camera_access_denied` (ruxsat yo'q),
/// `no_available_camera` (kamera yo'q, simulyator) yoki boshqa.
class ChatCameraException implements Exception {
  const ChatCameraException(this.code);

  final String code;

  bool get denied => code == 'camera_access_denied';
  bool get missing => code == 'no_available_camera';
}

/// Kamera bilan suratga olish. Testlarda [chatCameraProvider] soxtasi bilan.
abstract class ChatCamera {
  /// Bitta surat (JPEG, vaqtinchalik papkada). null — bekor qilindi.
  Future<PickedChatFile?> takePhoto();
}

final chatCameraProvider = Provider<ChatCamera>((ref) => ImagePickerChatCamera());

/// `image_picker` (flutter.dev): surat 85 sifat va uzun tomoni ≤ 2560 px
/// bilan JPEG. Android'da CAMERA ruxsati manifestda bor — paketning o'zi
/// kamera ochilishidan oldin so'raydi; rad etilsa `camera_access_denied`.
class ImagePickerChatCamera implements ChatCamera {
  @override
  Future<PickedChatFile?> takePhoto() async {
    if (AppLockTrip.blocking) return null;
    AppLockTrip.expectReturn();
    final XFile? shot;
    try {
      shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 2560,
        maxHeight: 2560,
        requestFullMetadata: false,
      );
    } on PlatformException catch (e) {
      throw ChatCameraException(e.code);
    }
    if (shot == null) return null;
    return PickedChatFile(
      path: shot.path,
      name: 'photo-${DateTime.now().millisecondsSinceEpoch}.jpg',
      size: await shot.length(),
      temp: true,
    );
  }
}

/// 📎 oynasi — Telegram'dagidek ([showChatAttachSheet]): galereya to'ri (birinchi katak — Kamera), pastda
/// Galereya · Fayl · Skaner (skaner bo'lsa — iPhone VisionKit, Android ML Kit) · Hujjat so'rash (faol advokat/yurist
/// buyurtma xonasida — [docAsk]). Galereyadan tanlanganlar darhol yuboriladi, kamera, skan va fayl — navbatga.
/// Server rad etadigan fayl qo'shilmaydi (qisqa xabar).
Future<ChatAttachPicked> pickChatAttachments(
  BuildContext context,
  WidgetRef ref, {
  ({String id, String name})? docAsk,
}) async {
  final l = AppLocalizations.of(context);
  final picker = ref.read(docPickerProvider);
  final camera = ref.read(chatCameraProvider);
  final platform = ref.read(voiceNotePlatformProvider);
  var canScan = false;
  try {
    canScan = await picker.scannerAvailable();
  } catch (_) {
    canScan = false;
  }
  if (!context.mounted) return _none;
  final result = await showChatAttachSheet(context, canScan: canScan, canAskDoc: docAsk != null);
  if (result == null || !context.mounted) return _none;
  switch (result.action) {
    case ChatAttachAction.gallery:
      return (files: _checked(context, result.files), send: true);
    case ChatAttachAction.docRequest:
      if (docAsk != null) await showDocRequestSheet(context, clientUserId: docAsk.id, clientName: docAsk.name);
      return _none;
    case ChatAttachAction.camera:
      try {
        final shot = await camera.takePhoto();
        if (shot == null || !context.mounted) return _none;
        return (files: _checked(context, [shot]), send: false);
      } on ChatCameraException catch (e) {
        if (!context.mounted) return _none;
        if (e.denied) {
          await showPermissionSheet(
            context,
            title: l.chatToolsCameraDeniedTitle,
            text: l.chatToolsCameraDeniedText,
            openSettings: platform.openSettings,
          );
        } else {
          showSnack(context, e.missing ? l.chatToolsNoCamera : l.commonOpenFailed);
        }
        return _none;
      }
    case ChatAttachAction.scan:
      try {
        final scan = await picker.scan(title: _scanTitle(l));
        if (scan == null || !context.mounted) return _none;
        return (
          files: _checked(context, [PickedChatFile(path: scan.path, name: scan.name, size: scan.size, temp: true)]),
          send: false,
        );
      } on DocScanException catch (e) {
        if (!context.mounted) return _none;
        if (e.camera) {
          await showPermissionSheet(
            context,
            title: l.chatToolsCameraDeniedTitle,
            text: l.chatToolsCameraDeniedText,
            openSettings: DocScanner.instance.openSettings,
          );
        } else {
          showSnack(context, l.commonOpenFailed);
        }
        return _none;
      }
    case ChatAttachAction.systemGallery:
    case ChatAttachAction.file:
      // Ilova qulfi turganda tizim oynasi ochilmaydi (qulf ustida chiqardi).
      if (AppLockTrip.blocking) return _none;
      final media = result.action == ChatAttachAction.systemGallery;
      List<PlatformFile> picked;
      AppLockTrip.expectReturn();
      try {
        picked = media
            ? await FilePicker.pickFiles(type: FileType.media)
            : await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: secureUploadExtensions);
      } catch (_) {
        if (context.mounted) showSnack(context, l.commonOpenFailed);
        return _none;
      }
      final add = <PickedChatFile>[];
      for (final f in picked) {
        final path = f.path;
        if (path == null) continue;
        add.add(PickedChatFile(path: path, name: f.name, size: f.lengthSync() ?? await f.length() ?? 0));
      }
      if (!context.mounted) return _none;
      return (files: _checked(context, add), send: false);
  }
}

/// Navbatdan olib tashlangan (yoki yuborilmay qolgan) vaqtinchalik fayllar —
/// kamera surati, skan — o'chiriladi (faqat ilovaning vaqtinchalik papkasida).
void discardPickedChatFiles(Iterable<PickedChatFile> files) {
  for (final f in files) {
    if (f.temp) unawaited(SystemDocPicker.discardTemp(f.path));
  }
}

/// Skan nomi: "Hujjat skani 14-05.pdf" (yuborilgan fayl nomi — suhbatdoshga ko'rinadi).
String _scanTitle(AppLocalizations l) {
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${l.chatToolsScanFile} ${two(now.hour)}-${two(now.minute)}';
}

/// Server rad etadigan fayl (tur, hajm) navbatga qo'shilmaydi — sababi qisqa xabarda.
List<PickedChatFile> _checked(BuildContext context, List<PickedChatFile> files) {
  final l = AppLocalizations.of(context);
  final ok = <PickedChatFile>[];
  for (final f in files) {
    final problem = uploadProblem(f.name, f.size);
    if (problem != null) {
      showSnack(context, uploadProblemText(l, problem));
      if (f.temp) unawaited(SystemDocPicker.discardTemp(f.path));
      continue;
    }
    ok.add(f);
  }
  return ok;
}
