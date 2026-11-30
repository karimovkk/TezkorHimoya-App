import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';

/// PDF varag'i (rasm): faqat ko'rinib turganda ([near]) chiziladi, ekrandan
/// uzoqlashganda rasm bo'shatiladi; kattalashtirilganda ([zoom]) aniqroq
/// rasm so'raladi. Chizilguncha — bo'sh oq varaq, xatoda — "Qayta urinish".
class DocImagePage extends StatefulWidget {
  const DocImagePage({
    super.key,
    required this.images,
    required this.index,
    required this.width,
    required this.near,
    this.zoom = 1,
    this.semanticsLabel,
  });

  final DocPageImages images;
  final int index;
  final double width;
  final bool near;
  final int zoom;
  final String? semanticsLabel;

  @override
  State<DocImagePage> createState() => _DocImagePageState();
}

class _DocImagePageState extends State<DocImagePage> {
  ui.Image? _image;
  double _px = 0;
  bool _failed = false;
  int _token = 0;

  double get _aspect {
    final s = widget.images.pageSizePt(widget.index);
    return s.width <= 0 ? 297 / 210 : s.height / s.width;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DocImagePage old) {
    super.didUpdateWidget(old);
    if (!identical(old.images, widget.images) || old.index != widget.index) _drop();
    _sync();
  }

  void _sync() {
    if (!widget.near) {
      _drop();
      return;
    }
    final want = (widget.width * MediaQuery.devicePixelRatioOf(context) * widget.zoom).roundToDouble();
    if (_failed || (_image != null && _px >= want * 0.9)) return;
    unawaited(_render(want));
  }

  Future<void> _render(double px) async {
    final token = ++_token;
    try {
      final image = await widget.images.render(widget.index, px);
      if (!mounted || token != _token) {
        image.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = image;
        _px = px;
        _failed = false;
      });
    } catch (_) {
      if (mounted && token == _token) setState(() => _failed = true);
    }
  }

  void _drop() {
    _token++;
    _image?.dispose();
    _image = null;
    _px = 0;
  }

  void _retry() {
    setState(() => _failed = false);
    _sync();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Semantics(
      container: true,
      image: true,
      label: widget.semanticsLabel,
      child: Container(
        width: widget.width,
        height: widget.width * _aspect,
        decoration: BoxDecoration(
          color: DocPalette.paper,
          borderRadius: BorderRadius.circular(DocSheet.radius),
          boxShadow: DocPalette.sheetShadow(),
        ),
        clipBehavior: Clip.antiAlias,
        child: image != null
            ? RawImage(image: image, fit: BoxFit.fill, filterQuality: FilterQuality.medium)
            : _failed
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppLocalizations.of(context).docViewerPageError,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: DocPalette.ink),
                    ),
                    const SizedBox(height: 8),
                    IconButton(
                      tooltip: AppLocalizations.of(context).commonRetry,
                      onPressed: _retry,
                      icon: const Icon(AppIcons.refresh, color: DocPalette.accent),
                    ),
                  ],
                ),
              )
            : null,
      ),
    );
  }
}
