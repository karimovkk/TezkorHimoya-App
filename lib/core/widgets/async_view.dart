import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'empty_view.dart';
import 'error_view.dart';
import 'loading_view.dart';

/// `AsyncValue` ning 4 holati: yuklanmoqda / xato ("Qayta urinish") / bo'sh / ma'lumot.
///
/// ```dart
/// AsyncView(
///   value: ref.watch(lawyersProvider),
///   onRetry: () => ref.invalidate(lawyersProvider),
///   isEmpty: (list) => list.isEmpty,
///   data: (list) => ListView(...),
/// )
/// ```
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.isEmpty,
    this.empty,
    this.loading,
    this.codes,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final Widget? loading;
  final Map<String, String>? codes;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      data: (d) => (isEmpty?.call(d) ?? false) ? (empty ?? const EmptyView()) : data(d),
      error: (e, _) => ErrorView(error: e, onRetry: onRetry, codes: codes),
      loading: () => loading ?? const LoadingView(),
    );
  }
}
