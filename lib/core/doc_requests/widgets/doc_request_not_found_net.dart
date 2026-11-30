import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../doc_requests_controller.dart';

/// Zaxira yo'l: hujjat shablonlari sahifasi so'rovni topmadi (404), lekin bu
/// id mijozga kelgan "Mijozdan hujjat so'rash" so'rovi bo'lsa (backend
/// bildirishnomada `document_request_id` ni ishlatgan bo'lishi mumkin) —
/// o'sha so'rov sahifasiga almashtiriladi. Aks holda [child] (avvalgi "topilmadi").
class DocRequestNotFoundNet extends ConsumerStatefulWidget {
  const DocRequestNotFoundNet({super.key, required this.requestId, required this.child});

  final String requestId;
  final Widget child;

  @override
  ConsumerState<DocRequestNotFoundNet> createState() => _DocRequestNotFoundNetState();
}

class _DocRequestNotFoundNetState extends ConsumerState<DocRequestNotFoundNet> {
  @override
  void initState() {
    super.initState();
    unawaited(_check());
  }

  Future<void> _check() async {
    final id = widget.requestId.trim();
    if (id.isEmpty || !ref.read(docRequestsEnabledProvider) || !ref.read(sessionProvider).isClient) return;
    try {
      final list = await ref.read(incomingDocRequestsProvider.future);
      if (!mounted || !list.items.any((r) => r.id == id)) return;
      GoRouter.of(context).replace(Routes.requestedDoc(id));
    } catch (_) {
      // Ro'yxatni o'qib bo'lmadi — "topilmadi" qoladi.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
