import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../purchases/purchase_detail_screen.dart';

/// Personal request history (FR-18).
class MyOrdersScreen extends ConsumerWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My requests')),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(myOrdersProvider),
        ),
        data: (list) => list.isEmpty
            ? const Center(child: Text('You have not made any requests yet.'))
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final o = list[i];
                  return ListTile(
                    title: Text(o.purchaseTitle),
                    subtitle: Text(
                      '${o.status.label} · ${formatMoney(o.totalMinor, o.currency)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            PurchaseDetailScreen(purchaseId: o.purchaseId),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
