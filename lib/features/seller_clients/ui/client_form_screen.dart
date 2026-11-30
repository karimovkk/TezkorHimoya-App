import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart' show docUploadPolicyProvider;
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart' show DocScanException;
import 'package:tezkor_himoya_app/core/doc_requests/doc_upload_rules.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/platform/passport_reader.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/mrz.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_input.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_form_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_phone_row.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_values_row.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/conflict_matches.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/passport_fill_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_docs_upload.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/situation_doc_rows.dart';

/// "Yangi mijoz" — Tezkor Himoyadan tashqari mijozni o'z bazasiga qo'shish
/// (alohida sahifa, ildiz navigatorida; natija `true` — saqlandi).
///
/// Forma to'plami bilan (2026-11-24, egasi: "shablon ko'rinish bo'lmasin"):
/// tepada glifli bosh ("Yangi mijoz" va bir gap), bo'limlar — "Mijoz"
/// (F.I.Sh. — majburiy, kamida 2 harf; telefon "+998 │"; JShShIR — 14
/// raqam; kompaniya), "Nizo tomonlari" (qarshi tomonlar va vakillar —
/// kapsulalar, vergul yoki "Qo'shish"), "Izoh"; har qatorda glif; pastda
/// bitta "Saqlash" (kutishda — aylana). Bo'limlar navbat bilan yumshoq
/// chiqadi ("Harakatni kamaytirish"da — darhol).
///
/// "Saqlash": avval manfaatlar to'qnashuvi tekshiriladi (xato bersa ham
/// saqlash davom etadi). Ehtimol topilsa — forma yopilmaydi, pastdan oyna:
/// mosliklar (ko'pi bilan 8 ta, ilova matni bilan), "Baribir saqlash" va
/// "Tuzatish" (mosliklar forma boshida qoladi, maydon o'zgarsa yo'qoladi).
/// 422 — maydonlar ostida; boshqa xato — forma oxirida. Saqlanmagan
/// ma'lumot bilan chiqishda — qizil tasdiq oynasi. JShShIR va telefon hech
/// qayerda saqlanmaydi va log qilinmaydi.
///
/// "Pasportdan to'ldirish" (2026-11-26, egasi: "aniq, tiniq, xatosiz ishlasin"; faqat pasport
/// o'qish bor telefonda — iPhone, iOS 16+): kamera pasport yoki ID-karta pastidagi MRZ ni o'qiydi,
/// nazorat raqamlari mos kelgan natija ikki marta ketma-ket chiqsagina qabul qilinadi
/// ([PassportReader]), keyin tasdiq oynasi — "Formaga qo'yish" bosilgandagina F.I.Sh. va JShShIR
/// yoziladi. Hujjat raqami va tug'ilgan sana hech qayerga yozilmaydi.
///
/// "Holat tafsilotlari" (2026-11-28, egasi: "mijozning holati degan text o'rniga pastidagi to'g'ri text; qo'shadigan
/// narsalar hammasi ixtiyoriy; holatga oid hujjatlarni biriktirish"): sarlavhasiz karta — matn (backendga alohida
/// `situation`, 4000 belgigacha) va hujjatlar (skan, galereya, fayl; ko'pi bilan [docsMax] ta). Mijoz saqlangach
/// hujjatlar uning «Fayllarim»dagi papkasiga yuklanadi ([ClientDocsUploader]); yuklanmay qolgani yo'qolmaydi —
/// «Fayllarim»da «Shu yerga yuklash» bilan kutib turadi.
///
/// Web: `NewClientModal` (`components/portal/ClientsPanel.tsx`), `AddClient` (desk).
class ClientFormScreen extends ConsumerStatefulWidget {
  const ClientFormScreen({super.key});

  @override
  ConsumerState<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends ConsumerState<ClientFormScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pinfl = TextEditingController();
  final _company = TextEditingController();
  final _opponentDraft = TextEditingController();
  final _representativeDraft = TextEditingController();
  final _notes = TextEditingController();
  final _situation = TextEditingController();
  final _scroll = ScrollController();
  final _conflictKey = GlobalKey();
  List<String> _opponents = const [];
  List<String> _representatives = const [];

  /// Holatga oid hujjatlar (hali yuklanmagan, vaqtinchalik nusxalar).
  List<PickedDocFile> _docs = const [];
  bool _docBusy = false;

  /// Mijoz saqlangach hujjatlar yuklanmoqda: nechtasi tugadi (null — yuklash yo'q).
  int? _uploaded;

  /// Fayllar tanlagichi — `dispose` da ham kerak (u yerda `ref` ishlatilmaydi).
  late final DocPicker _picker = ref.read(docPickerProvider);

  /// "Saqlash" bir marta bosilgan — mahalliy tekshiruv xatolari ko'rsatiladi.
  bool _tried = false;
  bool _leaving = false;

  /// Pasportdan to'ldirildi (kartada ✓) / kamera ochilmoqda.
  bool _passportFilled = false;
  bool _passportBusy = false;

  /// 422 maydon xatolari (backend kaliti → matn).
  Map<String, String> _server = const {};

  static const nameMax = 200;
  static const companyMax = 200;

  /// Holat — alohida `situation` (4000), izoh — `notes`.
  static const situationMax = ClientInput.situationMax;
  static const notesMax = 2000;
  static const pinflLength = 14;

  /// Biriktiriladigan hujjatlar soni.
  static const docsMax = 10;

  @override
  void initState() {
    super.initState();
    // Tanlagich `dispose` da ham kerak — `ref` o'sha yerda ishlatilmaydi.
    _picker;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _pinfl, _company, _opponentDraft, _representativeDraft, _notes, _situation]) {
      c.dispose();
    }
    _scroll.dispose();
    // Yuklanmagan va «Fayllarim» qutisiga berilmagan vaqtinchalik nusxalar (skan, galereya) o'chiriladi.
    for (final f in _docs) {
      unawaited(_picker.discard(f));
    }
    super.dispose();
  }

  bool get _dirty =>
      [
        _name,
        _phone,
        _pinfl,
        _company,
        _opponentDraft,
        _representativeDraft,
        _notes,
        _situation,
      ].any((c) => c.text.trim().isNotEmpty) ||
      _opponents.isNotEmpty ||
      _representatives.isNotEmpty ||
      _docs.isNotEmpty;

  /// Maydon o'zgardi: shu maydonning server xatosi va eski to'qnashuv yo'qoladi.
  /// Sahifa doim qayta quriladi — "saqlanmagan ma'lumot" (`PopScope.canPop`)
  /// yangi matn bo'yicha hisoblansin.
  void _edited([String field = '']) {
    ref.read(clientFormProvider.notifier).edited();
    setState(() {
      if (_server.containsKey(field)) _server = {..._server}..remove(field);
    });
  }

  String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  String? _nameError(AppLocalizations l) =>
      _server['name'] ?? (_tried && _name.text.trim().length < 2 ? l.sellerClientsNameShort : null);

  String? _phoneError(AppLocalizations l) {
    final text = _phone.text.trim();
    return _server['phone'] ?? (_tried && text.isNotEmpty && !isValidUzPhone(text) ? l.commonPhoneInvalid : null);
  }

  String? _pinflError(AppLocalizations l) {
    final digits = _digits(_pinfl.text);
    return _server['pinfl'] ??
        (_tried && digits.isNotEmpty && digits.length != pinflLength ? l.sellerClientsPinflInvalid : null);
  }

  /// Yozib turilgan qarshi tomon va vakillar ham kapsulaga o'tadi.
  void _commitDrafts() {
    final opponents = ClientInput.mergeValues(_opponents, _opponentDraft.text.split(RegExp(r'[,;\n]')));
    final representatives = ClientInput.mergeValues(
      _representatives,
      _representativeDraft.text.split(RegExp(r'[,;\n]')),
    );
    _opponentDraft.clear();
    _representativeDraft.clear();
    _opponents = opponents;
    _representatives = representatives;
  }

  ClientInput _input() {
    final phone = _phone.text.trim();
    return ClientInput(
      name: _name.text.trim(),
      phone: phone.isEmpty ? '' : normUzPhone(phone),
      pinfl: _digits(_pinfl.text),
      company: _company.text.trim(),
      opponents: _opponents,
      representatives: _representatives,
      situation: _situation.text.trim(),
      notes: _notes.text.trim(),
    );
  }

  Future<void> _submit({bool force = false}) async {
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _server = const {};
      _commitDrafts();
    });
    if (_nameError(l) != null || _phoneError(l) != null || _pinflError(l) != null) {
      unawaited(_scrollTo(0));
      return;
    }
    final outcome = await ref
        .read(clientFormProvider.notifier)
        .submit(_input(), force: force, needId: _docs.isNotEmpty);
    if (!mounted) return;
    switch (outcome) {
      case ClientSaved(:final id):
        final openFiles = await _uploadDocs(id);
        if (!mounted) return;
        setState(() => _leaving = true);
        Navigator.of(context).pop(true);
        // «Fayllarimni ochish» — forma yopilgach, ildiz navigatoridan (forma sahifasi endi yo'q).
        if (openFiles) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) openRoute(root, Routes.sellerFiles);
          });
        }
      case ClientConflictFound(:final result):
        final save = await _conflictSheet(result);
        if (!mounted) return;
        if (save) {
          await _submit(force: true);
        } else {
          _showConflict();
        }
      case ClientSaveFailed(:final error):
        final lang = Localizations.localeOf(context).toString();
        final fields = fieldErrorsOf(error, lang);
        setState(() => _server = {for (final e in fields.entries) _fieldOf(e.key): e.value});
      case ClientSaveIgnored():
        break;
    }
  }

  /// Mijoz saqlandi: hujjatlar uning papkasiga. Yuklanmay qolgani «Fayllarim» qutisiga qo'yiladi va qisqa oyna
  /// qayerda kutishini aytadi. true — «Fayllarimni ochish» tanlandi.
  Future<bool> _uploadDocs(String clientId) async {
    final docs = _docs;
    if (docs.isEmpty) return false;
    final l = AppLocalizations.of(context);
    setState(() => _uploaded = 0);
    final failed = await ref
        .read(clientDocsUploaderProvider)
        .upload(
          clientId: clientId,
          name: _name.text.trim(),
          files: docs,
          onFile: (done) {
            if (mounted) setState(() => _uploaded = done);
          },
        );
    // Hamma fayl endi yuklangan yoki qutida — forma ularni o'chirmaydi. Yuklash tugadi: aylana to'xtaydi.
    _docs = const [];
    if (failed.isNotEmpty) _toOutbox(failed);
    if (mounted) setState(() => _uploaded = null);
    if (failed.isEmpty || !mounted) return false;
    final open = await showActionSheet<bool>(
      context,
      builder: (sheet) => ActionSheet(
        icon: AppIcons.duoWarning,
        title: l.sellerClientsDocsFailedTitle(failed.length),
        lead: l.sellerClientsDocsFailedLead,
        confirmLabel: l.sellerClientsDocsOpenFiles,
        onConfirm: () => Navigator.of(sheet).pop(true),
        cancelLabel: l.sellerClientsDocsLater,
        onCancel: () => Navigator.of(sheet).pop(false),
      ),
    );
    return open ?? false;
  }

  void _toOutbox(List<PickedDocFile> files) => ref.read(shareOutboxProvider.notifier).put([
    for (final f in files) OutboxFile(path: f.path, name: f.name, size: f.size),
  ]);

  /// «Hujjat biriktirish»: manba oynasi (skaner bo'lsa — skanerlash, galereya, fayl), tekshiruv va ro'yxatga.
  /// Qatordagi aylana — faqat tanlagich ishlayotganda (oyna ochiq turganda emas).
  Future<void> _addDoc() async {
    final l = AppLocalizations.of(context);
    if (_docBusy) return;
    if (_docs.length >= docsMax) {
      showSnack(context, l.sellerClientsDocsLimit(docsMax));
      return;
    }
    FocusScope.of(context).unfocus();
    final policy = ref.read(docUploadPolicyProvider).value ?? DocUploadPolicy.defaults;
    bool scanner;
    try {
      scanner = await _picker.scannerAvailable();
    } catch (_) {
      scanner = false;
    }
    if (!mounted) return;
    final source = await showSelectSheet<DocPickSource>(
      context,
      title: l.sellerClientsDocsSheet,
      options: [
        if (scanner)
          SelectOption(
            value: DocPickSource.scan,
            label: l.docRequestsSourceScan,
            subtitle: l.docRequestsSourceScanHint,
            icon: AppIcons.cameraFill,
          ),
        SelectOption(
          value: DocPickSource.gallery,
          label: l.docRequestsSourceGallery,
          subtitle: l.docRequestsSourceGalleryHint,
          icon: AppIcons.gallery,
        ),
        SelectOption(
          value: DocPickSource.files,
          label: l.docRequestsSourceFiles,
          subtitle: l.docRequestsSourceFilesHint(policy.maxMb),
          icon: AppIcons.file,
        ),
      ],
    );
    if (source == null || !mounted || _docBusy) return;
    setState(() => _docBusy = true);
    try {
      final title = l.sellerClientsDocName(_docs.length + 1);
      final f = switch (source) {
        DocPickSource.scan => await _picker.scan(title: title),
        DocPickSource.gallery => await _picker.gallery(title: title),
        DocPickSource.files => await _picker.files(extensions: policy.extensions),
      };
      if (f == null) return;
      if (!mounted) {
        unawaited(_picker.discard(f));
        return;
      }
      final problem = policy.check(f);
      if (problem != null) {
        unawaited(_picker.discard(f));
        showSnack(context, switch (problem) {
          DocPickProblem.type => l.docRequestsErrType,
          DocPickProblem.tooBig => l.docRequestsErrTooBig(policy.maxMb),
          DocPickProblem.empty => l.docRequestsErrEmpty,
        });
        return;
      }
      setState(() => _docs = [..._docs, f]);
    } on DocScanException catch (_) {
      if (mounted) showSnack(context, l.docRequestsErrScanner);
    } catch (_) {
      if (mounted) showSnack(context, l.docRequestsErrPicker);
    } finally {
      if (mounted) setState(() => _docBusy = false);
    }
  }

  void _removeDoc(PickedDocFile f) {
    unawaited(_picker.discard(f));
    setState(() => _docs = [..._docs]..remove(f));
  }

  /// Backend maydon nomi (`body.phone`, `pinfl`) → forma maydoni.
  static String _fieldOf(String key) {
    final k = key.split('.').last.trim();
    return switch (k) {
      'name' || 'full_name' => 'name',
      'phone' => 'phone',
      'pinfl' => 'pinfl',
      'company' => 'company',
      'opponents' || 'opponent' => 'opponents',
      'representatives' => 'representatives',
      'notes' || 'note' => 'notes',
      'situation' => 'situation',
      _ => k,
    };
  }

  Future<bool> _conflictSheet(ConflictResult result) async {
    final l = AppLocalizations.of(context);
    return await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            // Ko'k ogohlantirish (xato emas). Qalqon belgisining katta rasmida
            // (shield_warning.png) tepada begona chiziq bor — oynada ishlatilmaydi.
            icon: AppIcons.duoWarning,
            title: l.sellerClientsConflictTitle,
            lead: l.sellerClientsConflictLead,
            confirmLabel: l.sellerClientsSaveAnyway,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.sellerClientsFix,
            onCancel: () => Navigator.of(sheet).pop(false),
            children: [ConflictMatches(key: const ValueKey('seller-client-form-sheet-matches'), result: result)],
          ),
        ) ??
        false;
  }

  /// "Tuzatish": mosliklar forma boshida ko'rinadi.
  void _showConflict() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _conflictKey.currentContext;
      if (!mounted || ctx == null) return;
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.05,
          duration: motionDurationOf(context, const Duration(milliseconds: 300)),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  Future<void> _readPassport() async {
    if (_passportBusy) return;
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _passportBusy = true);
    final result = await ref
        .read(passportReaderProvider)
        .scan(
          PassportScanTexts(
            title: l.sellerClientsPassportTitle,
            hint: l.sellerClientsPassportHint,
            reading: l.sellerClientsPassportReading,
            done: l.sellerClientsPassportDone,
            close: l.commonClose,
            torch: l.sellerClientsPassportTorch,
          ),
        );
    if (!mounted) return;
    setState(() => _passportBusy = false);
    switch (result) {
      case PassportRead(:final data):
        await _confirmPassport(data);
      case PassportScanCancelled():
        break;
      case PassportScanFailed(:final cameraDenied):
        if (cameraDenied) {
          await _cameraDeniedSheet();
        } else {
          showSnack(context, l.sellerClientsPassportFailed);
        }
    }
  }

  Future<void> _confirmPassport(MrzData data) async {
    final l = AppLocalizations.of(context);
    final replaces = _name.text.trim().isNotEmpty || (data.pinfl.isNotEmpty && _pinfl.text.trim().isNotEmpty);
    final apply = await showActionSheet<bool>(
      context,
      builder: (sheet) => ActionSheet(
        icon: AppIcons.duoIdCard,
        title: l.sellerClientsPassportSheetTitle,
        lead: l.sellerClientsPassportSheetLead,
        confirmLabel: l.sellerClientsPassportApply,
        onConfirm: () => Navigator.of(sheet).pop(true),
        cancelLabel: l.sellerClientsPassportAgain,
        onCancel: () => Navigator.of(sheet).pop(false),
        children: [PassportReadView(data: data, now: DateTime.now(), replaces: replaces)],
      ),
    );
    if (!mounted) return;
    if (apply == true) {
      HapticFeedback.selectionClick();
      setState(() {
        _name.text = data.fullName;
        if (data.pinfl.isNotEmpty) _pinfl.text = data.pinfl;
        _passportFilled = true;
      });
      _edited('name');
      _edited('pinfl');
    } else if (apply == false) {
      // "Qayta o'qish".
      await _readPassport();
    }
  }

  Future<void> _cameraDeniedSheet() async {
    final l = AppLocalizations.of(context);
    final open = await showActionSheet<bool>(
      context,
      builder: (sheet) => ActionSheet(
        icon: AppIcons.duoIdCard,
        title: l.sellerClientsPassportCameraTitle,
        lead: l.sellerClientsPassportCameraLead,
        confirmLabel: l.sellerClientsPassportOpenSettings,
        onConfirm: () => Navigator.of(sheet).pop(true),
        cancelLabel: l.commonClose,
        onCancel: () => Navigator.of(sheet).pop(false),
      ),
    );
    if (open == true) await ref.read(docScannerProvider).openSettings();
  }

  Future<void> _scrollTo(double offset) async {
    if (!_scroll.hasClients) return;
    await _scroll.animateTo(
      offset,
      duration: motionDurationOf(context, const Duration(milliseconds: 300)),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _confirmLeave() async {
    final l = AppLocalizations.of(context);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.duoWarning,
            title: l.commonDiscardTitle,
            lead: l.commonDiscardText,
            danger: true,
            confirmLabel: l.commonDiscardConfirm,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = ref.watch(clientFormProvider);
    final uploaded = _uploaded;
    // Mijoz saqlangach hujjatlar yuklanayotganda ham forma band.
    final busy = state.busy || uploaded != null;
    final conflict = state.conflict;
    final error = state.error;
    final formError = error != null && _server.isEmpty ? errorText(context, error) : '';
    // Ma'lum maydonga tegishli bo'lmagan 422 xatolari — forma oxirida.
    const known = {'name', 'phone', 'pinfl', 'company', 'opponents', 'representatives', 'notes', 'situation'};
    final otherServer = _server.entries.where((e) => !known.contains(e.key)).map((e) => e.value).toList();
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final passport = ref.watch(passportReaderAvailableProvider).value ?? false;
    return PopScope(
      canPop: !busy && (_leaving || !_dirty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) _confirmLeave();
      },
      child: FormScaffold(
        title: l.sellerClientsFormTitle,
        controller: _scroll,
        hero: FormHero(
          image: 'assets/images/glyphs/person_add.png',
          title: l.sellerClientsFormTitle,
          lead: l.sellerClientsFormHeroLead,
        ),
        saveBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (uploaded != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  l.sellerClientsDocsUploading(uploaded, _docs.isEmpty ? uploaded : _docs.length),
                  key: const ValueKey('seller-client-form-docs-progress'),
                  style: muted,
                  textAlign: TextAlign.center,
                ),
              ),
            FormSaveBar(
              key: const ValueKey('seller-client-form-save'),
              label: l.commonSave,
              state: busy ? FormSaveState.busy : FormSaveState.idle,
              onPressed: _submit,
            ),
          ],
        ),
        children: [
          if (conflict != null && conflict.potential)
            Column(
              key: _conflictKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StateBar(
                  // Ko'k uchburchak (shield_warning.png rasmida tepada begona chiziq bor).
                  icon: AppIcons.warning,
                  title: l.sellerClientsConflictTitle,
                  text: l.sellerClientsConflictLead,
                ),
                const SizedBox(height: 8),
                AppCard(
                  key: const ValueKey('seller-client-form-matches'),
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                  child: ConflictMatches(result: conflict),
                ),
              ],
            ),
          if (passport)
            PassportFillCard(
              filled: _passportFilled,
              busy: _passportBusy,
              onTap: busy || _passportBusy ? null : _readPassport,
            ),
          FormSection(
            title: l.sellerClientsFormClient,
            caption: l.sellerClientsFormOptional,
            children: [
              FormTextRow(
                key: const ValueKey('seller-client-form-name'),
                icon: AppIcons.person,
                label: l.sellerClientsName,
                controller: _name,
                hint: l.sellerClientsNameHint,
                error: _nameError(l),
                maxLength: nameMax,
                enabled: !busy,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _edited('name'),
              ),
              ClientPhoneRow(
                fieldKey: const ValueKey('seller-client-form-phone'),
                label: l.sellerClientsPhone,
                controller: _phone,
                error: _phoneError(l),
                enabled: !busy,
                onChanged: (_) => _edited('phone'),
              ),
              FormTextRow(
                key: const ValueKey('seller-client-form-pinfl'),
                icon: AppIcons.idCard,
                label: l.sellerClientsPinfl,
                controller: _pinfl,
                hint: l.sellerClientsPinflHint,
                error: _pinflError(l),
                enabled: !busy,
                keyboardType: TextInputType.number,
                textCapitalization: TextCapitalization.none,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(pinflLength),
                ],
                textInputAction: TextInputAction.next,
                onChanged: (_) => _edited('pinfl'),
              ),
              FormTextRow(
                key: const ValueKey('seller-client-form-company'),
                icon: AppIcons.organization,
                label: l.sellerClientsCompany,
                controller: _company,
                hint: l.sellerClientsCompanyHint,
                error: _server['company'],
                maxLength: companyMax,
                enabled: !busy,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _edited('company'),
              ),
            ],
          ),
          // Holat tafsilotlari (2026-11-27; 2026-11-28, egasi: "«Mijozning holati» o'rniga pastidagi to'g'ri text,
          // hammasi ixtiyoriy, holatga oid hujjatlar"): sarlavhasiz karta — matn va hujjatlar; mijoz ma'lumotidan
          // keyin, nizo tomonlaridan oldin.
          FormSection(
            key: const ValueKey('seller-client-form-situation-section'),
            children: [
              FormTextRow(
                key: const ValueKey('seller-client-form-situation'),
                icon: AppIcons.document,
                label: l.sellerClientsSituation,
                controller: _situation,
                hint: l.sellerClientsSituationHint,
                error: _server['situation'],
                maxLines: null,
                minLines: 4,
                maxLength: situationMax,
                enabled: !busy,
                keyboardType: TextInputType.multiline,
                onChanged: (_) => _edited('situation'),
              ),
              for (final f in _docs)
                SituationDocRow(
                  key: ValueKey('seller-client-form-doc-${f.path}'),
                  file: f,
                  enabled: !busy,
                  onRemove: () => _removeDoc(f),
                ),
              SituationAddDocRow(
                key: const ValueKey('seller-client-form-doc-add'),
                title: _docs.isEmpty ? l.sellerClientsDocsAdd : l.sellerClientsDocsAddMore,
                note: _docs.length >= docsMax ? l.sellerClientsDocsLimit(docsMax) : l.sellerClientsDocsNote,
                busy: _docBusy,
                onTap: busy || _docs.length >= docsMax ? null : _addDoc,
              ),
            ],
          ),
          FormSection(
            title: l.sellerClientsFormParties,
            caption: l.sellerClientsFormHeroNote,
            footer: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(l.sellerClientsValuesNote, style: muted),
            ),
            children: [
              ClientValuesRow(
                fieldKey: const ValueKey('seller-client-form-opponents'),
                icon: AppIcons.shieldWarning,
                label: l.sellerClientsOpponents,
                values: _opponents,
                draft: _opponentDraft,
                hint: l.sellerClientsValueHint,
                error: _server['opponents'],
                enabled: !busy,
                onDraftChanged: () => _edited('opponents'),
                onChanged: (v) => setState(() => _opponents = v),
              ),
              ClientValuesRow(
                fieldKey: const ValueKey('seller-client-form-representatives'),
                icon: AppIcons.group,
                label: l.sellerClientsRepresentatives,
                values: _representatives,
                draft: _representativeDraft,
                hint: l.sellerClientsValueHint,
                error: _server['representatives'],
                enabled: !busy,
                onDraftChanged: () => _edited('representatives'),
                onChanged: (v) => setState(() => _representatives = v),
              ),
            ],
          ),
          FormSection(
            children: [
              FormTextRow(
                key: const ValueKey('seller-client-form-notes'),
                icon: AppIcons.editNote,
                label: l.sellerClientsNotes,
                controller: _notes,
                hint: l.sellerClientsNotesHint,
                error: _server['notes'],
                maxLines: null,
                minLines: 3,
                maxLength: notesMax,
                enabled: !busy,
                keyboardType: TextInputType.multiline,
                onChanged: (_) => _edited('notes'),
              ),
            ],
          ),
          if (formError.isNotEmpty || otherServer.isNotEmpty)
            StateBar(
              key: const ValueKey('seller-client-form-error'),
              icon: AppIcons.warning,
              title: l.sellerClientsSaveError,
              text: [if (formError.isNotEmpty) formError, ...otherServer].join('\n'),
              tone: StateBarTone.danger,
            ),
        ],
      ),
    );
  }
}
