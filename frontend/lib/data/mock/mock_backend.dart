import '../../core/app_exception.dart';
import '../../models/models.dart';
import '../repositories.dart';

/// In-memory stand-in for the Spring Boot backend, so the app can be built and
/// demonstrated before the real API exists. It follows the same business
/// rules (deadline, thresholds, roles) so screens can be tested against it.
class MockBackend {
  MockBackend() {
    _seed();
  }

  static const _latency = Duration(milliseconds: 250);

  User? currentUser;
  int _id = 100;

  final List<Community> _communities = [];
  final Map<String, Purchase> _purchases = {};

  /// Quantities ordered by other residents (so aggregates look realistic).
  final Map<String, int> _othersQty = {};

  /// purchaseId -> my order
  final Map<String, Order> _orders = {};

  String _newId() => (_id++).toString();

  Future<T> run<T>(T Function() action) async {
    await Future<void>.delayed(_latency);
    return action();
  }

  void _seed() {
    _communities.add(
      const Community(
        id: 'c1',
        name: 'Green Yard, Block 12',
        description: 'Residents of block 12',
        role: CommunityRole.resident,
        memberCount: 38,
      ),
    );
    _purchases['p1'] = Purchase(
      id: 'p1',
      communityId: 'c1',
      title: 'Household essentials, January',
      organiserId: 'u-org',
      organiserName: 'Aigerim S.',
      status: PurchaseStatus.open,
      currency: 'KZT',
      closesAt: DateTime.now().add(const Duration(days: 3)),
      collectionInfo: 'Lobby of block 12, evening after confirmation',
      paymentInfo: 'Cash to the organiser on collection',
      products: const [
        Product(
          id: 'pr1',
          name: 'Laundry detergent',
          packageSize: '3',
          unit: 'kg',
          priceMinor: 459000,
          minQuantity: 20,
          totalQuantity: 14,
        ),
        Product(
          id: 'pr2',
          name: 'Dish soap',
          packageSize: '1',
          unit: 'l',
          priceMinor: 129000,
          minQuantity: 15,
          totalQuantity: 16,
        ),
        Product(
          id: 'pr3',
          name: 'Toilet paper',
          packageSize: '24',
          unit: 'rolls',
          priceMinor: 349000,
          minQuantity: 10,
          totalQuantity: 7,
        ),
      ],
    );
    _purchases['p2'] = Purchase(
      id: 'p2',
      communityId: 'c1',
      title: 'Rice and buckwheat',
      organiserId: 'u-org',
      organiserName: 'Aigerim S.',
      status: PurchaseStatus.readyForCollection,
      currency: 'KZT',
      closesAt: DateTime.now().subtract(const Duration(days: 5)),
      collectionInfo: 'Courtyard gazebo, Saturday 12:00-14:00',
      products: const [
        Product(
          id: 'pr4',
          name: 'Rice',
          packageSize: '5',
          unit: 'kg',
          priceMinor: 289000,
          minQuantity: 10,
          totalQuantity: 18,
        ),
      ],
    );
    _othersQty.addAll({'pr1': 14, 'pr2': 16, 'pr3': 7, 'pr4': 18});
  }

  Purchase _withTotals(Purchase p) {
    final mine = _orders[p.id];
    final products = p.products.map((pr) {
      final mineQty = (mine != null && mine.status != OrderStatus.cancelled)
          ? mine.quantityOf(pr.id)
          : 0;
      return Product(
        id: pr.id,
        name: pr.name,
        packageSize: pr.packageSize,
        unit: pr.unit,
        priceMinor: pr.priceMinor,
        minQuantity: pr.minQuantity,
        totalQuantity: (_othersQty[pr.id] ?? 0) + mineQty,
      );
    }).toList();
    return _copy(p, products: products);
  }

  Purchase _copy(
    Purchase p, {
    PurchaseStatus? status,
    List<Product>? products,
    String? collectionInfo,
    String? cancelReason,
  }) => Purchase(
    id: p.id,
    communityId: p.communityId,
    title: p.title,
    organiserId: p.organiserId,
    organiserName: p.organiserName,
    status: status ?? p.status,
    currency: p.currency,
    closesAt: p.closesAt,
    products: products ?? p.products,
    collectionInfo: collectionInfo ?? p.collectionInfo,
    paymentInfo: p.paymentInfo,
    cancelReason: cancelReason ?? p.cancelReason,
  );

  User _user() {
    final u = currentUser;
    if (u == null) throw AppException('Please sign in again.', statusCode: 401);
    return u;
  }

  Purchase _find(String id) {
    final p = _purchases[id];
    if (p == null) throw AppException('Purchase not found.', statusCode: 404);
    return p;
  }

  void _requireOrganiser(Purchase p) {
    if (p.organiserId != _user().id) {
      throw AppException('Only the organiser can do this.', statusCode: 403);
    }
  }

  void _requireStatus(Purchase p, PurchaseStatus s) {
    if (p.status != s) {
      throw AppException(
        'Not allowed in status "${p.status.label}".',
        statusCode: 409,
      );
    }
  }

  // ---- auth -------------------------------------------------------------

  Future<User> signIn(String email, String name) => run(() {
    if (!email.contains('@')) throw AppException('Enter a valid email.');
    // The mock organiser of the seeded community is "u-org".
    final u = User(id: 'u-me', email: email, displayName: name);
    currentUser = u;
    return u;
  });

  // ---- communities ------------------------------------------------------

  Future<List<Community>> communities() => run(() {
    _user();
    return List.of(_communities);
  });

  Future<Community> createCommunity(String name, String description) => run(() {
    _user();
    if (name.trim().isEmpty) throw AppException('Enter a community name.');
    final c = Community(
      id: _newId(),
      name: name.trim(),
      description: description.trim(),
      role: CommunityRole.organiser,
      memberCount: 1,
      inviteCode: 'JOIN$_id',
    );
    _communities.add(c);
    return c;
  });

  Future<Community> joinCommunity(String code) => run(() {
    _user();
    if (code.trim().toUpperCase() != 'GREEN12') {
      throw AppException('Invalid invitation code.', statusCode: 404);
    }
    return _communities.firstWhere((c) => c.id == 'c1');
  });

  // ---- purchases --------------------------------------------------------

  Future<List<Purchase>> purchases(String communityId) => run(() {
    _user();
    return _purchases.values
        .where((p) => p.communityId == communityId)
        .map(_withTotals)
        .toList();
  });

  Future<Purchase> purchase(String id) => run(() => _withTotals(_find(id)));

  Future<Purchase> createDraft(String communityId, NewPurchase n) => run(() {
    final u = _user();
    if (n.products.isEmpty) throw AppException('Add at least one product.');
    final id = _newId();
    final p = Purchase(
      id: id,
      communityId: communityId,
      title: n.title,
      organiserId: u.id,
      organiserName: u.displayName,
      status: PurchaseStatus.draft,
      currency: n.currency,
      closesAt: n.closesAt,
      collectionInfo: n.collectionInfo,
      paymentInfo: n.paymentInfo,
      products: [
        for (final pr in n.products)
          Product(
            id: _newId(),
            name: pr.name,
            packageSize: pr.packageSize,
            unit: pr.unit,
            priceMinor: pr.priceMinor,
            minQuantity: pr.minQuantity,
            totalQuantity: 0,
          ),
      ],
    );
    _purchases[id] = p;
    return p;
  });

  Future<Purchase> _transition(
    String id,
    PurchaseStatus from,
    PurchaseStatus to, {
    String? collectionInfo,
    String? reason,
  }) => run(() {
    final p = _find(id);
    _requireOrganiser(p);
    _requireStatus(p, from);
    final updated = _copy(
      p,
      status: to,
      collectionInfo: collectionInfo,
      cancelReason: reason,
    );
    _purchases[id] = updated;
    return _withTotals(updated);
  });

  Future<Purchase> publish(String id) =>
      _transition(id, PurchaseStatus.draft, PurchaseStatus.open);

  Future<Purchase> confirm(String id) => _transition(
    id,
    PurchaseStatus.awaitingConfirmation,
    PurchaseStatus.confirmed,
  );

  Future<Purchase> markReady(String id, String info) => _transition(
    id,
    PurchaseStatus.confirmed,
    PurchaseStatus.readyForCollection,
    collectionInfo: info,
  );

  Future<Purchase> complete(String id) => _transition(
    id,
    PurchaseStatus.readyForCollection,
    PurchaseStatus.completed,
  );

  Future<Purchase> cancel(String id, String reason) => run(() {
    final p = _find(id);
    _requireOrganiser(p);
    if (p.status.isTerminal) {
      throw AppException('The purchase is already finished.', statusCode: 409);
    }
    final updated = _copy(
      p,
      status: PurchaseStatus.cancelled,
      cancelReason: reason,
    );
    _purchases[id] = updated;
    return _withTotals(updated);
  });

  /// Demo helper: simulates the server closing the purchase at its deadline.
  void closeNow(String id) {
    final p = _find(id);
    final allMet = _withTotals(p).products.every((x) => x.thresholdMet);
    _purchases[id] = _copy(
      p,
      status: allMet
          ? PurchaseStatus.awaitingConfirmation
          : PurchaseStatus.unsuccessful,
    );
  }

  // ---- orders -----------------------------------------------------------

  Future<Order?> myOrder(String purchaseId) => run(() {
    _user();
    return _orders[purchaseId];
  });

  Future<Order> submit(String purchaseId, List<OrderLine> lines) => run(() {
    _user();
    final p = _find(purchaseId);
    if (p.status != PurchaseStatus.open ||
        !p.closesAt.isAfter(DateTime.now())) {
      throw AppException(
        'This purchase is closed for requests.',
        statusCode: 409,
      );
    }
    final active = lines.where((l) => l.quantity > 0).toList();
    if (active.isEmpty) throw AppException('Select at least one product.');
    var total = 0;
    for (final l in active) {
      final pr = p.products.firstWhere(
        (x) => x.id == l.productId,
        orElse: () => throw AppException('Unknown product.'),
      );
      total += pr.priceMinor * l.quantity;
    }
    final existing = _orders[purchaseId];
    final order = Order(
      id: existing?.id ?? _newId(),
      purchaseId: purchaseId,
      purchaseTitle: p.title,
      status: OrderStatus.active,
      lines: active,
      totalMinor: total,
      currency: p.currency,
    );
    _orders[purchaseId] = order;
    return order;
  });

  Future<void> cancelOrder(String purchaseId) => run(() {
    _user();
    final p = _find(purchaseId);
    final existing = _orders[purchaseId];
    if (existing == null) {
      throw AppException('No request to cancel.', statusCode: 404);
    }
    if (p.status != PurchaseStatus.open ||
        !p.closesAt.isAfter(DateTime.now())) {
      throw AppException(
        'This purchase is closed for changes.',
        statusCode: 409,
      );
    }
    _orders[purchaseId] = Order(
      id: existing.id,
      purchaseId: purchaseId,
      purchaseTitle: existing.purchaseTitle,
      status: OrderStatus.cancelled,
      lines: existing.lines,
      totalMinor: existing.totalMinor,
      currency: existing.currency,
    );
  });

  Future<List<Order>> orders() => run(() {
    _user();
    return _orders.values.toList();
  });
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._b);
  final MockBackend _b;

  @override
  Future<User?> restoreSession() async => null;

  @override
  Future<User> login(String email, String password) async {
    if (password.length < 6) {
      throw AppException('Invalid email or password.', statusCode: 401);
    }
    return _b.signIn(email, email.split('@').first);
  }

  @override
  Future<User> register(
    String email,
    String password,
    String displayName,
  ) async {
    if (password.length < 6) {
      throw AppException('Password must be at least 6 characters.');
    }
    return _b.signIn(email, displayName);
  }

  @override
  Future<void> logout() async => _b.currentUser = null;
}

class MockCommunityRepository implements CommunityRepository {
  MockCommunityRepository(this._b);
  final MockBackend _b;

  @override
  Future<List<Community>> myCommunities() => _b.communities();

  @override
  Future<Community> create(String name, String description) =>
      _b.createCommunity(name, description);

  @override
  Future<Community> join(String inviteCode) => _b.joinCommunity(inviteCode);
}

class MockPurchaseRepository implements PurchaseRepository {
  MockPurchaseRepository(this._b);
  final MockBackend _b;

  @override
  Future<List<Purchase>> list(String communityId) => _b.purchases(communityId);

  @override
  Future<Purchase> get(String purchaseId) => _b.purchase(purchaseId);

  @override
  Future<Purchase> createDraft(String communityId, NewPurchase purchase) =>
      _b.createDraft(communityId, purchase);

  @override
  Future<Purchase> publish(String purchaseId) => _b.publish(purchaseId);

  @override
  Future<Purchase> confirm(String purchaseId) => _b.confirm(purchaseId);

  @override
  Future<Purchase> markReady(String purchaseId, String collectionInfo) =>
      _b.markReady(purchaseId, collectionInfo);

  @override
  Future<Purchase> complete(String purchaseId) => _b.complete(purchaseId);

  @override
  Future<Purchase> cancel(String purchaseId, String reason) =>
      _b.cancel(purchaseId, reason);
}

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this._b);
  final MockBackend _b;

  @override
  Future<Order?> myOrder(String purchaseId) => _b.myOrder(purchaseId);

  @override
  Future<Order> submit(String purchaseId, List<OrderLine> lines) =>
      _b.submit(purchaseId, lines);

  @override
  Future<void> cancel(String purchaseId) => _b.cancelOrder(purchaseId);

  @override
  Future<List<Order>> myOrders() => _b.orders();
}
