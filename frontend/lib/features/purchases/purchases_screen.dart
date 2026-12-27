import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import 'create_purchase_screen.dart';
import 'purchase_detail_screen.dart';

/// Purchases of one community (FR-06).
class PurchasesScreen extends ConsumerWidget {
  const PurchasesScreen({super.key, required this.community});

  final Community community;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchases = ref.watch(purchasesProvider(community.id));
    return Scaffold(
      appBar: AppBar(title: Text(community.name)),
      body: purchases.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(purchasesProvider(community.id)),
        ),
        data: (list) => list.isEmpty
            ? const Center(child: Text('No group purchases yet.'))
            : RefreshIndicator(
                onRefresh: () async =>
                    ref.refresh(purchasesProvider(community.id).future),
                child: ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = list[i];
                    return ListTile(
                      title: Text(p.title),
                      subtitle: Text(
                        'Closes ${formatDateTime(p.closesAt)} · ${p.organiserName}',
                      ),
                      trailing: StatusChip(status: p.status),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PurchaseDetailScreen(purchaseId: p.id),
                          ),
                        );
                        ref.invalidate(purchasesProvider(community.id));
                      },
                    );
                  },
                ),
              ),
      ),
      floatingActionButton: community.isOrganiser
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('New purchase'),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CreatePurchaseScreen(communityId: community.id),
                  ),
                );
                ref.invalidate(purchasesProvider(community.id));
              },
            )
          : null,
    );
  }
}
