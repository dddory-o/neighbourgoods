import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

/// Purchase details, resident request (FR-07..09) and organiser actions
/// (FR-12..14, FR-17).
class PurchaseDetailScreen extends ConsumerStatefulWidget {
  const PurchaseDetailScreen({super.key, required this.purchaseId});

  final String purchaseId;

  @override
  ConsumerState<PurchaseDetailScreen> createState() =>
      _PurchaseDetailScreenState();
}

class _PurchaseDetailScreenState extends ConsumerState<PurchaseDetailScreen> {
  /// productId -> quantity chosen on screen (not yet saved).
  Map<String, int>? _draft;
  bool _busy = false;

  void _reload() {
    ref.invalidate(purchaseProvider(widget.purchaseId));
    ref.invalidate(myOrderProvider(widget.purchaseId));
    ref.invalidate(myOrdersProvider);
    _draft = null;
  }

  Future<void> _guard(Future<void> Function() action, {String? done}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (done != null && mounted) showMessage(context, done);
      _reload();
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  int _total(Purchase p) => p.products.fold(
    0,
    (sum, pr) => sum + pr.priceMinor * (_draft?[pr.id] ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    final purchaseAsync = ref.watch(purchaseProvider(widget.purchaseId));
    final orderAsync = ref.watch(myOrderProvider(widget.purchaseId));
    final me = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Group purchase')),
      body: purchaseAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(purchaseProvider(widget.purchaseId)),
        ),
        data: (purchase) {
          final order = orderAsync.value;
          _draft ??= {
            for (final pr in purchase.products)
              pr.id: (order != null && order.status != OrderStatus.cancelled)
                  ? order.quantityOf(pr.id)
                  : 0,
          };
          final isOrganiser = me != null && me.id == purchase.organiserId;
          // Display only: the server enforces the deadline (BR-08).
          final canEdit = purchase.looksOpen;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                purchase.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  StatusChip(status: purchase.status),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Organiser: ${purchase.organiserName}')),
                ],
              ),
              const SizedBox(height: 8),
              Text('Closes: ${formatDateTime(purchase.closesAt)}'),
              if (purchase.collectionInfo != null)
                Text('Collection: ${purchase.collectionInfo}'),
              if (purchase.paymentInfo != null)
                Text('Payment (outside the app): ${purchase.paymentInfo}'),
              if (purchase.cancelReason != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Cancelled: ${purchase.cancelReason}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const Divider(height: 32),
              Text('Products', style: Theme.of(context).textTheme.titleMedium),
              for (final pr in purchase.products)
                _ProductRow(
                  purchase: purchase,
                  product: pr,
                  quantity: _draft![pr.id] ?? 0,
                  editable: canEdit && !_busy,
                  onChanged: (q) => setState(() => _draft![pr.id] = q),
                ),
              const SizedBox(height: 8),
              if (order != null)
                Text(
                  'My request: ${order.status.label}, '
                  '${formatMoney(order.totalMinor, order.currency)}',
                ),
              if (canEdit) ...[
                const SizedBox(height: 8),
                Text(
                  'Total (preview): ${formatMoney(_total(purchase), purchase.currency)}',
                ),
                const Text(
                  'The server confirms the final total.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy || _total(purchase) == 0
                      ? null
                      : () => _guard(() async {
                          final lines = [
                            for (final e in _draft!.entries)
                              if (e.value > 0)
                                OrderLine(productId: e.key, quantity: e.value),
                          ];
                          await ref
                              .read(orderRepositoryProvider)
                              .submit(purchase.id, lines);
                        }, done: 'Request saved'),
                  child: Text(
                    order == null || order.status == OrderStatus.cancelled
                        ? 'Submit request'
                        : 'Update request',
                  ),
                ),
                if (order != null && order.status == OrderStatus.active)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _guard(
                            () => ref
                                .read(orderRepositoryProvider)
                                .cancel(purchase.id),
                            done: 'Request cancelled',
                          ),
                    child: const Text('Cancel my request'),
                  ),
              ],
              if (isOrganiser) ..._organiserActions(purchase),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _organiserActions(Purchase p) {
    final repo = ref.read(purchaseRepositoryProvider);
    final actions = <Widget>[];

    void add(String label, Future<void> Function() run, {String? done}) {
      actions.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            onPressed: _busy ? null : () => _guard(run, done: done),
            child: Text(label),
          ),
        ),
      );
    }

    switch (p.status) {
      case PurchaseStatus.draft:
        add('Publish', () => repo.publish(p.id), done: 'Published');
        break;
      case PurchaseStatus.awaitingConfirmation:
        add(
          'Confirm with supplier',
          () => repo.confirm(p.id),
          done: 'Confirmed',
        );
        break;
      case PurchaseStatus.confirmed:
        add('Mark ready for collection', () async {
          final info = await askText(
            context,
            title: 'Collection details',
            label: 'Where and when',
          );
          if (info != null) await repo.markReady(p.id, info);
        }, done: 'Participants can now see the collection details');
        break;
      case PurchaseStatus.readyForCollection:
        add('Mark completed', () => repo.complete(p.id), done: 'Completed');
        break;
      default:
        break;
    }
    if (!p.status.isTerminal) {
      add('Cancel purchase', () async {
        final reason = await askText(
          context,
          title: 'Cancel purchase',
          label: 'Reason (visible to participants)',
        );
        if (reason != null) await repo.cancel(p.id, reason);
      });
    }
    if (actions.isEmpty) return actions;
    return [
      const Divider(height: 32),
      Text('Organiser', style: Theme.of(context).textTheme.titleMedium),
      ...actions,
    ];
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.purchase,
    required this.product,
    required this.quantity,
    required this.editable,
    required this.onChanged,
  });

  final Purchase purchase;
  final Product product;
  final int quantity;
  final bool editable;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final progress = product.minQuantity == 0
        ? 1.0
        : (product.totalQuantity / product.minQuantity).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      '${product.packageSize} ${product.unit} · '
                      '${formatMoney(product.priceMinor, purchase.currency)}',
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: editable && quantity > 0
                    ? () => onChanged(quantity - 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$quantity'),
              IconButton(
                onPressed: editable ? () => onChanged(quantity + 1) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 2),
          Text(
            'Ordered ${product.totalQuantity} of minimum ${product.minQuantity}'
            '${product.thresholdMet ? ' ✓' : ''}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
