import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_screen_share_stage.dart';

/// Video qo'ng'iroq sahnasi (tasdiqlangan prototip `call_v1`): bitta
/// suhbatdosh videosi — butun ekranda (chetidan chetigacha); bir necha
/// ishtirokchi — katak (ikki kishi — ustma-ust, ko'prog'i — ikki ustun).
/// [padding] — katak uchun tepadagi sarlavha va pastdagi panel joyi.
///
/// Ekran ulashish, so'zlovchi ko'rinishi va mahkamlash (2026-11-23, web
/// `CallRoom.tsx` 2005-2018, 2367-2447) — tanlov [pickStage] da, ustuvorlik:
/// mahkamlangan > ekran ulashish > gapirayotgan > birinchi:
/// - kimdir ekranini ulashsa — alohida sahna ([CallScreenShareStage]):
///   ekran butunligicha, kattalashtiriladi, ulashuvchining kamerasi kichik
///   oynada, qolganlar pastki qatorda;
/// - plitkani bosish — mahkamlash: u katta, qolganlar pastki qatorda (ekran
///   ulashish ham o'z plitkasi bilan); katta plitkani bosish — bo'shatish;
/// - chapda tepada «Panjara | So'zlovchi» (ikki va undan ko'p kishida);
///   so'zlovchi ko'rinishida katta plitkada oxirgi gapirgan.
/// Bitta suhbatdosh (ekran ulashmasa) — avvalgidek butun ekran. Holat shu
/// vidjetda (qo'ng'iroq ekrani o'zgarmaydi); mahkamlangan odam chiqib ketsa
/// — mahkamlash bo'shaydi. Taymer va animatsiya yo'q — tinch turganda kadr
/// so'ralmaydi.
class CallStage extends StatefulWidget {
  const CallStage({
    super.key,
    required this.peers,
    required this.padding,
    this.photos = const {},
    this.recording = const {},
    this.initialLayout = CallLayout.grid,
    this.stripEndInset = 0,
  });

  final List<CallPeer> peers;
  final EdgeInsets padding;

  /// Ishtirokchilar rasmi (`identity` → havola; `GET call` ro'yxatidan).
  final Map<String, String> photos;

  /// Uchrashuvni yozib olayotganlar (`identity`) — katakda ism oldida qizil nuqta.
  final Set<String> recording;

  /// Boshlang'ich ko'rinish (dizayn ko'rinishlari va testlar uchun).
  final CallLayout initialLayout;

  /// Pastki qator oxiridagi bo'sh joy: o'ng pastdagi o'z kamerangiz oynasi
  /// (`CallSelfView`) oxirgi plitkani yopmasin — qator oxirigacha surilganda
  /// hamma plitka ko'rinadi (qo'ng'iroq ekrani beradi; 0 — yo'q).
  final double stripEndInset;

  /// Pastki qatordagi plitka o'lchami.
  static const stripTile = Size(84, 112);
  static const stripGap = 8.0;

  @override
  State<CallStage> createState() => CallStageState();
}

/// Holat — ko'rinish va mahkamlash testlarda tekshiriladi.
class CallStageState extends State<CallStage> {
  late CallLayout layout = widget.initialLayout;
  CallPin? pinned;

  /// Oxirgi gapirgan ishtirokchi (so'zlovchi ko'rinishi uchun).
  String? speaker;

  @override
  void initState() {
    super.initState();
    _noteSpeaker();
  }

  @override
  void didUpdateWidget(CallStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _noteSpeaker();
    final pin = pinned;
    if (pin == null) return;
    // Mahkamlangan odam chiqib ketdi (yoki ekranini yopdi) — bo'shaydi.
    final still = widget.peers.any((p) => p.identity == pin.identity && (!pin.screen || p.screen != null));
    if (!still) pinned = null;
  }

  void _noteSpeaker() {
    for (final p in widget.peers) {
      if (p.speaking) {
        speaker = p.identity;
        return;
      }
    }
  }

  void _pin(CallPin pin) => setState(() {
    pinned = pin;
    layout = CallLayout.speaker;
  });

  void _unpin() => setState(() => pinned = null);

  void _setLayout(CallLayout next) => setState(() {
    layout = next;
    if (next == CallLayout.grid) pinned = null;
  });

  Widget _tile(CallPeer p, {bool compact = false, bool screen = false, bool big = false}) {
    final l = AppLocalizations.of(context);
    final pin = CallPin(p.identity, screen: screen);
    final isPinned = big && pinned == pin;
    return CallPeerTile(
      key: ValueKey('${p.identity}${screen ? '#screen' : ''}${big ? '#stage' : ''}'),
      peer: p,
      photoUrl: widget.photos[p.identity] ?? '',
      recording: widget.recording.contains(p.identity),
      compact: compact,
      showScreen: screen,
      pinned: isPinned,
      tapHint: isPinned ? l.callQualityUnpin : l.callQualityPin,
      // Katta plitka: mahkamlangan bo'lsa — bo'shatish, gapirayotganni kuzatayotgan
      // bo'lsa — shu odamni mahkamlash; kichik plitka — mahkamlash.
      onTap: isPinned ? _unpin : () => _pin(pin),
    );
  }

  @override
  Widget build(BuildContext context) {
    final peers = widget.peers;
    final pick = pickStage(peers, layout: layout, pinned: pinned, speaker: speaker);
    final sharing = pick.stage != null && pick.share;
    // Bitta suhbatdosh (ekran ulashmasa) — butun ekran, avvalgidek.
    if (peers.length <= 1 && !sharing) {
      final withVideo = peers.where((p) => p.video != null).toList();
      if (withVideo.isNotEmpty) {
        return ColoredBox(
          color: AppColors.callShade,
          child: CallVideoView(track: withVideo.first.video!),
        );
      }
    }
    final toggle = peers.length >= 2 && !sharing;
    final inner = widget.padding + const EdgeInsets.symmetric(horizontal: 10, vertical: 8);
    final Widget body;
    if (sharing) {
      body = _shareStage(pick);
    } else if (pick.isGrid) {
      body = _grid(peers, inner);
    } else {
      body = _speakerStage(pick, inner);
    }
    if (!toggle) return body;
    return Stack(
      fit: StackFit.expand,
      children: [
        body,
        Positioned(
          left: inner.left + 8,
          top: inner.top + 8,
          child: _LayoutToggle(value: layout, onChanged: _setLayout),
        ),
      ],
    );
  }

  Widget _grid(List<CallPeer> peers, EdgeInsets inner) {
    if (peers.length == 2) {
      return Padding(
        padding: inner,
        child: Column(
          children: [
            Expanded(child: _tile(peers[0])),
            const SizedBox(height: 8),
            Expanded(child: _tile(peers[1])),
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final rows = (peers.length / 2).ceil();
        final w = (box.maxWidth - inner.horizontal - 8) / 2;
        final h = (box.maxHeight - inner.vertical - 8 * (rows - 1)) / math.max(1, rows);
        // Hammasi sig'sa — ekranni to'ldiradi; kataklar juda yassi bo'lib
        // qolsa — 3:4 kataklar suriladi.
        final ratio = h > 0 && w / h <= 1.4 ? w / h : 3 / 4;
        return GridView.builder(
          padding: inner,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: ratio,
          ),
          itemCount: peers.length,
          itemBuilder: (_, i) => _tile(peers[i]),
        );
      },
    );
  }

  /// Katta plitka va pastki qator (mahkamlangan yoki gapirayotgan).
  Widget _speakerStage(CallStagePick pick, EdgeInsets inner) {
    final stage = pick.stage!;
    final strip = _strip(pick);
    return Padding(
      padding: inner,
      child: Column(
        children: [
          Expanded(child: _tile(stage, big: true)),
          if (strip != null) ...[const SizedBox(height: CallStage.stripGap), strip],
        ],
      ),
    );
  }

  /// Ekran ulashish sahnasi: ekran tepada, qolganlar pastki qatorda.
  Widget _shareStage(CallStagePick pick) {
    final stage = pick.stage!;
    final strip = _strip(pick);
    final bottom = widget.padding.bottom + 8;
    final stripSpace = strip == null ? 0.0 : CallStage.stripTile.height + CallStage.stripGap;
    return Stack(
      fit: StackFit.expand,
      children: [
        CallScreenShareStage(
          peer: stage,
          padding: widget.padding.copyWith(bottom: widget.padding.bottom + stripSpace),
          onCamera: stage.camera == null ? null : () => _pin(CallPin(stage.identity)),
        ),
        if (strip != null) Positioned(left: 10, right: 10, bottom: bottom, child: strip),
      ],
    );
  }

  /// Pastki qator: boshqa ekran ulashishlar, keyin ishtirokchilar
  /// (gorizontal suriladi). Bo'sh bo'lsa — null.
  Widget? _strip(CallStagePick pick) {
    final tiles = [
      for (final p in pick.shares) _tile(p, compact: true, screen: true),
      for (final p in pick.strip) _tile(p, compact: true),
    ];
    if (tiles.isEmpty) return null;
    return SizedBox(
      height: CallStage.stripTile.height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.only(end: widget.stripEndInset),
        itemCount: tiles.length,
        separatorBuilder: (_, _) => const SizedBox(width: CallStage.stripGap),
        itemBuilder: (_, i) => SizedBox(width: CallStage.stripTile.width, child: tiles[i]),
      ),
    );
  }
}

/// «Panjara | So'zlovchi» — qorong'i shaffof kapsulada ikki belgi (har biri
/// 48 pt); tanlangani — oq doira, qora belgi (qo'ng'iroq tugmalari uslubi).
class _LayoutToggle extends StatelessWidget {
  const _LayoutToggle({required this.value, required this.onChanged});

  final CallLayout value;
  final ValueChanged<CallLayout> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.callShade.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.14), width: 0.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Segment(
              icon: value == CallLayout.grid ? AppIcons.dashboardActive : AppIcons.dashboard,
              label: l.callQualityLayoutGrid,
              selected: value == CallLayout.grid,
              onTap: () => onChanged(CallLayout.grid),
            ),
            _Segment(
              icon: value == CallLayout.speaker ? AppIcons.userFocusFill : AppIcons.userFocus,
              label: l.callQualityLayoutSpeaker,
              selected: value == CallLayout.speaker,
              onTap: () => onChanged(CallLayout.speaker),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = motionDurationOf(context, const Duration(milliseconds: 180));
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          splashFactory: NoSplash.splashFactory,
          highlightShape: BoxShape.circle,
          highlightColor: AppColors.callOnDark.withValues(alpha: 0.16),
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.callOnDark : AppColors.callOnDark.withValues(alpha: 0),
                ),
                child: ExcludeSemantics(
                  child: Icon(icon, size: 20, color: selected ? AppColors.callInk : AppColors.callOnDark),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
