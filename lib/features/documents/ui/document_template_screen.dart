import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/screen_privacy_scope.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/documents/data/models/doc_template.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_template_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_template_preview_controller.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_detail_skeleton.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_template_desk.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_template_header.dart';

/// Shablon sahifasi (faqat ko'rish; 2026-11-20 dan "Varaq + O'qish"
/// ko'ruvchisi bilan).
///
/// Tepadan pastga:
/// 1. Bosh (xizmat sahifasi uslubida): yo'nalish belgisi, qalin nom,
///    "Iqtisodiy · O'zbekcha (lotin)" va tavsif. `AppBar` da nom — sahifadagi
///    nom surilib ketgach.
/// 2. "Stol": namunaning haqiqiy birinchi varag'i (himoyalangan) va BITTA
///    asosiy tugma "Hujjatni ko'rish" → to'liq ekranli ko'ruvchi
///    ([openDocViewer]: oq A4 varaqlar, "O'qish" rejimi, ekran himoyasi).
///    Word fayli bor shablonda — asl DOCX (hisobga ochiq bo'lsa), aks holda
///    matnli namuna.
///
/// Sahifa hech narsa yaratmaydi va yubormaydi.
class DocumentTemplateScreen extends ConsumerStatefulWidget {
  const DocumentTemplateScreen({super.key, required this.templateId});

  final String templateId;

  @override
  ConsumerState<DocumentTemplateScreen> createState() => _DocumentTemplateScreenState();
}

class _DocumentTemplateScreenState extends ConsumerState<DocumentTemplateScreen> {
  final _scroll = ScrollController();
  final _headerKey = GlobalKey();

  /// `AppBar` da shablon nomi (sahifa boshi ekrandan chiqib ketgan). Alohida
  /// bildirgich: chegaradan o'tilganda faqat nom qayta quriladi (avval butun
  /// sahifa — himoyalangan varaq bilan — surish o'rtasida qayta qurilardi,
  /// 2026-11-21, iPhone 11 Pro).
  final _titled = ValueNotifier<bool>(false);

  /// Namunaning varaqlar soni (0 — hali noma'lum).
  int _pages = 0;

  /// Ko'ruvchi ochiq (tez ikki marta bosilsa ikkinchisi ochilmaydi).
  bool _viewing = false;

  /// Asl Word nusxasini ko'rsatib bo'lmasligi aniqlandi (hisobga ochiq emas —
  /// 402/403, fayl yo'q yoki o'qilmadi): shu sahifada qayta so'ralmaydi —
  /// matnli namuna.
  bool _originalClosed = false;

  /// Nom bloki (AppBar'dagi nom shu ekrandan chiqqanda paydo bo'ladi).
  final _titleKey = GlobalKey();

  /// Ro'yxatning yuqori chekinishi.
  static const _top = 4.0;

  String get _id => widget.templateId;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _titled.dispose();
    super.dispose();
  }

  /// `AppBar` dagi nom — sahifadagi nom bloki ekrandan chiqqanda (tavsif va
  /// belgilar kutilmaydi).
  void _onScroll() {
    final header = _headerKey.currentContext?.findRenderObject();
    final title = _titleKey.currentContext?.findRenderObject();
    if (header is! RenderBox || !header.attached || !header.hasSize || !_scroll.hasClients) return;
    var bottom = header.size.height;
    if (title is RenderBox && title.attached && title.hasSize) {
      bottom = title.localToGlobal(Offset(0, title.size.height), ancestor: header).dy;
    }
    _titled.value = _scroll.offset > _top + bottom - 12;
  }

  /// `{{field}}` kalitlarining yorliqlari (anketadan).
  static Map<String, String> _labelsOf(DocTemplate tpl) => {
    for (final q in tpl.questionnaire)
      if (q.name.isNotEmpty) q.name: q.label,
  };

  // ── Amallar ────────────────────────────────────────────────────────

  /// Hujjatni to'liq ekranli ko'ruvchida ochadi: namuna, himoyalangan
  /// (ekran rasmi va yozuvi yo'q, ulashish/saqlash yo'q).
  ///
  /// Asl ko'rinish: shablonning Word fayli bo'lsa (`has_source_file`) — avval
  /// o'sha toza DOCX so'raladi va asl jadval, tekislash va oraliqlari bilan
  /// chiziladi (web `ServiceDocumentView` kabi). Fayl ochiq bo'lmasa yoki
  /// o'qilmasa — backend chizgan matnli namuna (tuzilishi qoidalar bilan
  /// tiklanadi). Namuna hali yuklanmagan yoki xato bo'lsa — ko'ruvchi o'zi
  /// yuklaydi ("Qayta urinish").
  Future<void> _openViewer(DocTemplate tpl) async {
    if (_viewing) return;
    final l = AppLocalizations.of(context);
    final labels = _labelsOf(tpl);
    final sample = ref.read(docTemplatePreviewProvider(_id));
    final text = sample.value;
    final DocSource source;
    if (tpl.card.hasSourceFile && !_originalClosed) {
      source = DocSource.load(() => _loadOriginal(labels));
    } else if (text != null && text.trim().isNotEmpty && !sample.isLoading && !sample.hasError) {
      source = DocSource.text(text, labels: labels);
    } else {
      source = DocSource.load(() => _loadSample(labels));
    }
    _viewing = true;
    try {
      await openDocViewer(
        context,
        DocViewerArgs(
          title: serverText(context, tpl.card.title),
          subtitle: l.documentsViewerSample,
          source: source,
          protected: true,
          errorCodes: {'document_sample_empty': l.documentsPreviewError},
        ),
      );
    } finally {
      _viewing = false;
    }
  }

  /// Ko'ruvchi uchun namuna (xato bo'lgan yoki bo'sh kelgan bo'lsa — qayta
  /// so'raladi). Bo'sh matn — xato (ko'ruvchida "Qayta urinish").
  Future<DocSource> _loadSample(Map<String, String> labels) async {
    if (!mounted) throw StateError('DocumentTemplateScreen: closed');
    final p = docTemplatePreviewProvider(_id);
    final cur = ref.read(p);
    if (cur.hasError || (cur.hasValue && (cur.value ?? '').trim().isEmpty)) ref.invalidate(p);
    final text = await ref.read(p.future);
    if (text.trim().isEmpty) throw ApiError(404, code: 'document_sample_empty');
    return DocSource.text(text, labels: labels);
  }

  /// Asl Word nusxasi (toza DOCX) — bo'lmasa matnli namuna ([_loadSample]).
  Future<DocSource> _loadOriginal(Map<String, String> labels) async {
    try {
      final file = await ref.read(docTemplateFilesProvider).original(_id);
      if (DocFileViewer.kindOf(file) == DocFileKind.docx) {
        final bytes = file.bytes is Uint8List ? file.bytes as Uint8List : Uint8List.fromList(file.bytes);
        final doc = await DocxReader.readInBackground(bytes);
        if (doc.blocks.isNotEmpty) return DocSource.blocks(doc.blocks, doc.spec);
      }
      _originalClosed = true;
    } on ApiError catch (e) {
      // Hisobga ochiq emas (402), ruxsat yo'q, fayl yo'q yoki o'qilmadi (415) —
      // shu sahifada qayta so'ralmaydi. Tarmoq xatosida — keyingi safar yana.
      if (e.status == 402 || e.isForbidden || e.isNotFound || e.status == 415) _originalClosed = true;
    } catch (_) {
      // Kutilmagan xato — matnli namuna.
    }
    return _loadSample(labels);
  }

  // ── Qurilish ───────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final template = ref.watch(docTemplateProvider(_id));
    final tpl = template.value;
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: tpl == null
            ? null
            : ValueListenableBuilder<bool>(
                valueListenable: _titled,
                builder: (context, titled, _) => AnimatedSwitcher(
                  duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                  // Kalitsiz o'tish: tez surib-qaytarilganda ikkita bo'sh nom bir vaqtda so'nib
                  // turadi — standart (bola kaliti bilan) o'tish kalitlari takrorlanardi.
                  transitionBuilder: _fade,
                  child: titled
                      ? _BarTitle(key: const ValueKey('doc-bar-title'), text: serverText(context, tpl.card.title))
                      : const SizedBox.shrink(),
                ),
              ),
      ),
      // Namuna (birinchi varaq) himoyalangan: sahifa ko'rinib turgan
      // paytda ekran rasmi va yozuvi taqiqlanadi.
      body: ScreenPrivacyScope(
        child: template.when(
          skipLoadingOnRefresh: true,
          loading: () => const DocDetailSkeleton.template(),
          error: (e, _) => e is ApiError && e.isNotFound
              ? EmptyView(
                  icon: AppIcons.duoDocument,
                  title: l.documentsTemplateMissing,
                  message: l.documentsTemplateMissingText,
                  action: WideButton(
                    label: l.documentsTitle,
                    icon: AppIcons.arrowLeft,
                    kind: WideButtonKind.tonal,
                    onPressed: () => context.canPop() ? context.pop() : context.go(Routes.documents),
                  ),
                )
              : ErrorView(error: e, onRetry: () => ref.invalidate(docTemplateProvider(_id))),
          data: _content,
        ),
      ),
    );
  }

  Widget _content(DocTemplate tpl) {
    final sample = ref.watch(docTemplatePreviewProvider(_id));
    return RefreshIndicator.adaptive(
      onRefresh: () async {
        ref.invalidate(docTemplatePreviewProvider(_id));
        try {
          await ref.read(docTemplatePreviewProvider(_id).future);
        } catch (_) {
          // Namuna xatosi stolning o'zida ko'rinadi.
        }
      },
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, _top, 16, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          FadeSlideIn(
            child: KeyedSubtree(
              key: _headerKey,
              child: DocTemplateHeader(card: tpl.card, titleKey: _titleKey),
            ),
          ),
          const SizedBox(height: 20),
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: DocTemplateDesk(
              sample: sample,
              labels: _labelsOf(tpl),
              pages: _pages,
              onPageCount: (n) {
                if (mounted && n != _pages) setState(() => _pages = n);
              },
              onOpen: () => unawaited(_openViewer(tpl)),
            ),
          ),
        ],
      ),
    );
  }
}

/// `AppBar` dagi shablon nomi: o'raladi va kerak bo'lsa kichrayadi — "…" yo'q.
/// Sarlavha almashinuvi: [AnimatedSwitcher] ning standart so'nishi, lekin
/// kalitsiz — har yozuv o'z tartib raqami bilan kalitlanadi (bo'sh nomlar
/// bir vaqtda ikkita bo'lsa ham kalitlar takrorlanmaydi).
Widget _fade(Widget child, Animation<double> animation) => FadeTransition(opacity: animation, child: child);

class _BarTitle extends StatelessWidget {
  const _BarTitle({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: kToolbarHeight - 8),
        // AppBar nomni bir qatorda "…" bilan kesadi — bu yerda o'raladi.
        child: DefaultTextStyle.merge(
          softWrap: true,
          overflow: TextOverflow.clip,
          child: FitText(
            text,
            minScale: 0.5,
            fitHeight: true,
            style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700, height: 1.2),
          ),
        ),
      ),
    ),
  );
}
