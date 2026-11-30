import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import '../../logic/chat_text.dart';
import '../../logic/picked_chat_file.dart';

/// Tanlangan, hali yuborilmagan fayllar (izoh bilan birga yuboriladi):
/// sarlavha, "Tozalash" va gorizontal fayl kartochkalari. Rasm (kamera yoki
/// galereya) — kichik nusxasi bilan; kamera bergan ma'nosiz nom o'rniga "Rasm".
class ChatPendingFiles extends StatelessWidget {
  const ChatPendingFiles({super.key, required this.files, required this.onRemove, required this.onClear, this.onEdit});

  final List<PickedChatFile> files;
  final ValueChanged<PickedChatFile> onRemove;
  final VoidCallback onClear;

  /// Rasmni yuborishdan oldin tahrirlash (kesish, burish, chizish, yashirish); null — yo'q.
  final ValueChanged<PickedChatFile>? onEdit;

  /// Tahrirlanadigan rasm (JPEG/PNG/WebP/HEIC).
  static bool editable(PickedChatFile f) {
    final n = f.name.toLowerCase();
    return n.endsWith('.jpg') ||
        n.endsWith('.jpeg') ||
        n.endsWith('.png') ||
        n.endsWith('.webp') ||
        n.endsWith('.heic');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final thumb = (34 * MediaQuery.devicePixelRatioOf(context)).round();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.chatTrayTitle(files.length),
                    style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                TextButton(onPressed: onClear, child: Text(l.chatTrayClear)),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final f in files)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Container(
                      width: 210,
                      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 0, 4),
                      decoration: BoxDecoration(
                        color: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          if (onEdit != null && editable(f))
                            Semantics(
                              button: true,
                              label: l.commonImageEditAction,
                              child: GestureDetector(
                                key: ValueKey('chat-pending-edit-${f.path}'),
                                onTap: () => onEdit!(f),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    _Thumb(file: f, cacheSize: thumb),
                                    Positioned(
                                      right: -4,
                                      bottom: -4,
                                      child: Container(
                                        width: 18,
                                        height: 18,
                                        decoration: BoxDecoration(
                                          color: cs.primary,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: cs.surface, width: 1.5),
                                        ),
                                        child: Icon(AppIcons.edit, size: 10, color: cs.onPrimary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            _Thumb(file: f, cacheSize: thumb),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Uzun fayl nomi — ikki qator (juda uzuni oxirida qisqaradi).
                                Text(
                                  _name(l, f),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge,
                                ),
                                if (f.size > 0)
                                  Text(
                                    formatFileSize(f.size),
                                    style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: l.chatDiscard,
                            onPressed: () => onRemove(f),
                            icon: Icon(AppIcons.close, size: 16, color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Kamera/skaner bergan ma'nosiz nom o'rniga "Rasm" / "Fayl · PDF".
  static String _name(AppLocalizations l, PickedChatFile f) {
    if (!isMachineFileName(f.name)) return f.name;
    if (imageNamePattern.hasMatch(f.name)) return l.chatImageGeneric;
    final dot = f.name.lastIndexOf('.');
    final ext = dot < 0 ? '' : f.name.substring(dot + 1).toUpperCase();
    return ext.isEmpty ? l.chatFileGeneric : '${l.chatFileGeneric} · $ext';
  }
}

/// Fayl belgisi; rasm bo'lsa — kichik nusxasi (o'qib bo'lmasa — belgi).
class _Thumb extends StatelessWidget {
  const _Thumb({required this.file, required this.cacheSize});

  final PickedChatFile file;
  final int cacheSize;

  @override
  Widget build(BuildContext context) {
    final icon = IconTile(
      icon: imageNamePattern.hasMatch(file.name)
          ? AppIcons.image
          : (file.name.toLowerCase().endsWith('.pdf') ? AppIcons.filePdf : AppIcons.document),
      size: 34,
    );
    final ext = file.name.toLowerCase();
    final raster = ext.endsWith('.jpg') || ext.endsWith('.jpeg') || ext.endsWith('.png') || ext.endsWith('.webp');
    if (!raster) return icon;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        File(file.path),
        width: 34,
        height: 34,
        fit: BoxFit.cover,
        cacheWidth: cacheSize,
        errorBuilder: (_, _, _) => icon,
      ),
    );
  }
}
