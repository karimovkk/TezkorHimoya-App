import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';

/// Ekranni GoRouter ichida ochadi: boshqa yo'l ochilsa, `route:<manzil>`
/// matni ko'rinadi (navigatsiyani tekshirish uchun).
Widget drRouterApp(
  Widget child, {
  required List<Override> overrides,
  Locale locale = const Locale('uz'),
  ThemeMode theme = ThemeMode.light,
}) {
  Widget target(GoRouterState s) => Scaffold(body: Text('route:${s.uri}'));
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, _) => child),
      GoRoute(path: '/:a', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b/:c', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b/:c/:d', builder: (_, s) => target(s)),
    ],
  );
  return ProviderScope(
    retry: (_, _) => null,
    overrides: overrides,
    child: MaterialApp.router(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: theme,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      routerConfig: router,
    ),
  );
}

/// Oyna ochadigan tugmali sahifa: [open] oynani ochadi, natija [results] ga yoziladi.
class DrSheetHost extends StatelessWidget {
  const DrSheetHost({super.key, required this.open, required this.results});

  final Future<Object?> Function(BuildContext context) open;
  final List<Object?> results;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Builder(
        builder: (context) =>
            TextButton(onPressed: () async => results.add(await open(context)), child: const Text('open')),
      ),
    ),
  );
}
