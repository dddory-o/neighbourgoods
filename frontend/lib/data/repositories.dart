import '../models/models.dart';

/// The UI talks only to these interfaces. There are two implementations:
/// `data/mock` (in-memory, works without a backend) and `data/remote`
/// (Spring Boot over HTTPS + JSON). Switch with --dart-define=USE_MOCK.

abstract class AuthRepository {
  /// Restores the saved session on app start. Null if signed out.
  Future<User?> restoreSession();
  Future<User> login(String email, String password);
  Future<User> register(String email, String password, String displayName);
  Future<void> logout();
}

abstract class CommunityRepository {
  Future<List<Community>> myCommunities();
  Future<Community> create(String name, String description);

  /// Joining twice must not create a duplicate membership (FR-03).
  Future<Community> join(String inviteCode);
}

abstract class PurchaseRepository {
  Future<List<Purchase>> list(String communityId);
  Future<Purchase> get(String purchaseId);
  Future<Purchase> createDraft(String communityId, NewPurchase purchase);
  Future<Purchase> publish(String purchaseId);
  Future<Purchase> confirm(String purchaseId);
  Future<Purchase> markReady(String purchaseId, String collectionInfo);
  Future<Purchase> complete(String purchaseId);
  Future<Purchase> cancel(String purchaseId, String reason);
}

abstract class OrderRepository {
  /// Null if the user has no request for this purchase.
  Future<Order?> myOrder(String purchaseId);

  /// Creates or replaces the user's request. The server recalculates totals.
  Future<Order> submit(String purchaseId, List<OrderLine> lines);

  Future<void> cancel(String purchaseId);
  Future<List<Order>> myOrders();
}
