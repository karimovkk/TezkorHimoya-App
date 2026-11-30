import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_file_row.dart';

/// "Ish natijasi" kapsulasining ichi: topshirilgan natija matni (4000
/// belgigacha) va fayllar (Bearer bilan yuklanadi va ochiladi).
///
/// Web: `components/marketplace/OrderExtras.tsx` (`ResultBlock`).
class SellerOrderResult extends ConsumerWidget {
  const SellerOrderResult({super.key, required this.order});

  final SellerOrder order;

  static const textMax = 4000;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final o = order;
    final text = o.resultText.length > textMax ? o.resultText.substring(0, textMax) : o.resultText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (text.isNotEmpty) Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
        for (final f in o.resultFiles) ...[
          const SizedBox(height: 8),
          SellerFileRow(name: f.name, download: () => ref.read(sellerOrderProvider(o.id).notifier).download(f.url)),
        ],
      ],
    );
  }
}
