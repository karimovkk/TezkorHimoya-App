import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';

/// Ro'yxat sahifasining tanasi: tepada filtr ([filter]), ostida kartalar
/// (birinchi 6 tasi ketma-ket yumshoq chiqadi), pastga tortib yangilash.
/// Filtrda hech narsa bo'lmasa — jonli belgi va izoh ([emptyIcon],
/// [emptyText]). [listKey] — filtr almashganda ro'yxat silliq almashadi.
/// Sahifa menyu ustida ochiladi — pastdan xavfsiz hudud qoldiriladi.
class CaseListBody extends StatelessWidget {
  const CaseListBody({
    super.key,
    required this.filter,
    required this.listKey,
    required this.cards,
    required this.onRefresh,
    required this.emptyIcon,
    required this.emptyText,
  });

  final Widget filter;
  final Key listKey;
  final List<Widget> cards;
  final Future<void> Function() onRefresh;
  final IconData emptyIcon;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 2, 16, 8), child: filter),
        Expanded(
          child: AnimatedSwitcher(
            duration: motionDurationOf(context, const Duration(milliseconds: 220)),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: CaseCardsList(
              key: listKey,
              cards: cards,
              onRefresh: onRefresh,
              emptyIcon: emptyIcon,
              emptyText: emptyText,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartalar ro'yxati (filtrsiz qismi): birinchi 6 tasi ketma-ket yumshoq
/// chiqadi, pastga tortib yangilash; bo'sh bo'lsa — [CaseFilterEmpty].
class CaseCardsList extends StatelessWidget {
  const CaseCardsList({
    super.key,
    required this.cards,
    required this.onRefresh,
    required this.emptyIcon,
    required this.emptyText,
  });

  final List<Widget> cards;
  final Future<void> Function() onRefresh;
  final IconData emptyIcon;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
        itemCount: cards.isEmpty ? 1 : cards.length,
        itemBuilder: (context, i) {
          if (cards.isEmpty) return CaseFilterEmpty(icon: emptyIcon, text: emptyText);
          final card = Padding(padding: const EdgeInsets.only(bottom: 12), child: cards[i]);
          return i < 6
              ? FadeSlideIn(
                  delay: Duration(milliseconds: 40 * i),
                  child: card,
                )
              : card;
        },
      ),
    );
  }
}

/// Filtrda hech narsa yo'q: jonli belgi (`EmptyView` o'lchamida) va izoh.
class CaseFilterEmpty extends StatelessWidget {
  const CaseFilterEmpty({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 56, 24, 8),
      child: Column(
        children: [
          IconBadge(icon: icon, size: EmptyView.badgeSize),
          const SizedBox(height: EmptyView.badgeGap),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Hali hech narsa yo'q (yoki bo'lim yopiq): jonli belgi, sarlavha va izoh;
/// pastga tortib yangilash shu holatda ham ishlaydi.
class CaseEmptyRefresh extends StatelessWidget {
  const CaseEmptyRefresh({super.key, required this.onRefresh, required this.icon, required this.message, this.title});

  final Future<void> Function() onRefresh;
  final IconData icon;
  final String message;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (c.maxHeight - bottom).clamp(0.0, double.infinity)),
            child: EmptyView(icon: icon, title: title, message: message),
          ),
        ),
      ),
    );
  }
}
