import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class _ProductForm {
  final name = TextEditingController();
  final packageSize = TextEditingController();
  final unit = TextEditingController();
  final price = TextEditingController();
  final minQty = TextEditingController();

  void dispose() {
    name.dispose();
    packageSize.dispose();
    unit.dispose();
    price.dispose();
    minQty.dispose();
  }
}

/// Organiser creates a draft purchase (FR-05) and can publish it right away.
class CreatePurchaseScreen extends ConsumerStatefulWidget {
  const CreatePurchaseScreen({super.key, required this.communityId});

  final String communityId;

  @override
  ConsumerState<CreatePurchaseScreen> createState() =>
      _CreatePurchaseScreenState();
}

class _CreatePurchaseScreenState extends ConsumerState<CreatePurchaseScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _collection = TextEditingController();
  final _payment = TextEditingController();
  final List<_ProductForm> _products = [_ProductForm()];
  DateTime _closesAt = DateTime.now().add(const Duration(days: 3));
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _collection.dispose();
    _payment.dispose();
    for (final p in _products) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _closesAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_closesAt),
    );
    if (time == null) return;
    setState(
      () => _closesAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _save({required bool publish}) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final purchase = NewPurchase(
        title: _title.text.trim(),
        currency: 'KZT',
        closesAt: _closesAt,
        collectionInfo: _collection.text.trim().isEmpty
            ? null
            : _collection.text.trim(),
        paymentInfo: _payment.text.trim().isEmpty ? null : _payment.text.trim(),
        products: [
          for (final p in _products)
            NewProduct(
              name: p.name.text.trim(),
              packageSize: p.packageSize.text.trim(),
              unit: p.unit.text.trim(),
              priceMinor: parseMinor(p.price.text)!,
              minQuantity: int.parse(p.minQty.text.trim()),
            ),
        ],
      );
      final repo = ref.read(purchaseRepositoryProvider);
      final draft = await repo.createDraft(widget.communityId, purchase);
      if (publish) await repo.publish(draft.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New group purchase')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Closing time'),
              subtitle: Text(formatDateTime(_closesAt)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: _pickDeadline,
            ),
            TextFormField(
              controller: _collection,
              decoration: const InputDecoration(
                labelText: 'Collection place and time',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _payment,
              decoration: const InputDecoration(
                labelText: 'Payment conditions (outside the app)',
              ),
            ),
            const Divider(height: 32),
            Text('Products', style: Theme.of(context).textTheme.titleMedium),
            const Text(
              'Prices, minimum quantities and the closing time cannot be changed after publishing.',
              style: TextStyle(fontSize: 12),
            ),
            for (var i = 0; i < _products.length; i++) _productCard(i),
            TextButton.icon(
              onPressed: () => setState(() => _products.add(_ProductForm())),
              icon: const Icon(Icons.add),
              label: const Text('Add product'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : () => _save(publish: true),
              child: const Text('Save and publish'),
            ),
            TextButton(
              onPressed: _busy ? null : () => _save(publish: false),
              child: const Text('Save as draft'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _productCard(int i) {
    final p = _products[i];
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: p.name,
                    decoration: const InputDecoration(labelText: 'Product'),
                    validator: _required,
                  ),
                ),
                if (_products.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () =>
                        setState(() => _products.removeAt(i).dispose()),
                  ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: p.packageSize,
                    decoration: const InputDecoration(
                      labelText: 'Package size',
                    ),
                    validator: _required,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: p.unit,
                    decoration: const InputDecoration(labelText: 'Unit'),
                    validator: _required,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: p.price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Price, KZT'),
                    validator: (v) =>
                        parseMinor(v ?? '') == null ? 'Invalid price' : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: p.minQty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Min. quantity',
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      return (n == null || n < 1) ? 'Whole number ≥ 1' : null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
