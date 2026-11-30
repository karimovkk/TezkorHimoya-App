import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_page_title.dart';

import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

/// Mijoz kartasidagi bo'lim sahifasi (Ishlari, Nazorat ro'yxati, Tarix): sarlavha va mazmun.
/// Mazmun har qurilishda provayderlardan olinadi ([builder]) — belgilash va yangilanish shu yerda ham ko'rinadi.
class ClientSectionPage extends ConsumerWidget {
  const ClientSectionPage({super.key, required this.title, required this.builder, required this.onRefresh});

  final String title;
  final List<Widget> Function(BuildContext context, WidgetRef ref) builder;
  final Future<void> Function() onRefresh;

  /// Ildiz navigatorida, mijoz kartasi ustida.
  static Future<void> open(
    BuildContext context, {
    required String title,
    required List<Widget> Function(BuildContext context, WidgetRef ref) builder,
    required Future<void> Function() onRefresh,
  }) => Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => ClientSectionPage(title: title, builder: builder, onRefresh: onRefresh),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = builder(context, ref);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: ClientPageTitle(title)),
      body: RefreshIndicator.adaptive(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 8, 16, 28 + MediaQuery.paddingOf(context).bottom),
          children: [
            for (final (i, w) in children.indexed) ...[if (i > 0) const SizedBox(height: 20), w],
          ],
        ),
      ),
    );
  }
}
