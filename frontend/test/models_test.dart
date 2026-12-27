import 'package:flutter_test/flutter_test.dart';

import 'package:neighbourgoods/core/format.dart';
import 'package:neighbourgoods/data/mock/mock_backend.dart';
import 'package:neighbourgoods/models/models.dart';

void main() {
  test('Purchase.fromJson parses the backend contract', () {
    final p = Purchase.fromJson({
      'id': 7,
      'communityId': 1,
      'title': 'Rice',
      'organiserId': 3,
      'organiserName': 'Aigerim',
      'status': 'AWAITING_CONFIRMATION',
      'currency': 'KZT',
      'closesAt': '2027-01-10T12:00:00Z',
      'products': [
        {
          'id': 1,
          'name': 'Rice',
          'packageSize': '5',
          'unit': 'kg',
          'priceMinor': 289000,
          'minQuantity': 10,
          'totalQuantity': 12,
        },
      ],
    });
    expect(p.status, PurchaseStatus.awaitingConfirmation);
    expect(p.products.single.thresholdMet, isTrue);
  });

  test('money uses integer minor units', () {
    expect(formatMoney(289050, 'KZT'), '2890.50 KZT');
    expect(parseMinor('12,5'), 1250);
    expect(parseMinor('abc'), isNull);
  });

  test('mock rejects requests after the deadline', () async {
    final b = MockBackend();
    await b.signIn('a@b.kz', 'A');
    b.closeNow('p1');
    expect(
      () => b.submit('p1', [const OrderLine(productId: 'pr1', quantity: 1)]),
      throwsA(isA<Exception>()),
    );
  });
}
