import '../../core/api_client.dart';
import '../../core/app_exception.dart';
import '../../core/endpoints.dart';
import '../../core/token_storage.dart';
import '../../models/models.dart';
import '../repositories.dart';

Map<String, dynamic> _map(dynamic data) => data as Map<String, dynamic>;

List<Map<String, dynamic>> _list(dynamic data) =>
    (data as List).cast<Map<String, dynamic>>();

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStorage _tokens;

  @override
  Future<User?> restoreSession() async {
    if (await _tokens.read() == null) return null;
    try {
      return User.fromJson(_map(await _api.get(Endpoints.me)));
    } on AppException catch (e) {
      if (e.isUnauthorized) {
        await _tokens.clear();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<User> login(String email, String password) async {
    final data = await _api.post(
      Endpoints.login,
      body: {'email': email, 'password': password},
    );
    final session = AuthSession.fromJson(_map(data));
    await _tokens.write(session.token);
    return session.user;
  }

  @override
  Future<User> register(
    String email,
    String password,
    String displayName,
  ) async {
    final data = await _api.post(
      Endpoints.register,
      body: {'email': email, 'password': password, 'displayName': displayName},
    );
    final session = AuthSession.fromJson(_map(data));
    await _tokens.write(session.token);
    return session.user;
  }

  @override
  Future<void> logout() => _tokens.clear();
}

class RemoteCommunityRepository implements CommunityRepository {
  RemoteCommunityRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Community>> myCommunities() async =>
      _list(await _api.get(Endpoints.communities))
          .map(Community.fromJson)
          .toList();

  @override
  Future<Community> create(String name, String description) async =>
      Community.fromJson(
        _map(
          await _api.post(
            Endpoints.communities,
            body: {'name': name, 'description': description},
          ),
        ),
      );

  @override
  Future<Community> join(String inviteCode) async => Community.fromJson(
    _map(
      await _api.post(
        Endpoints.joinCommunity,
        body: {'inviteCode': inviteCode.trim()},
      ),
    ),
  );
}

class RemotePurchaseRepository implements PurchaseRepository {
  RemotePurchaseRepository(this._api);

  final ApiClient _api;

  Purchase _one(dynamic data) => Purchase.fromJson(_map(data));

  @override
  Future<List<Purchase>> list(String communityId) async =>
      _list(await _api.get(Endpoints.communityPurchases(communityId)))
          .map(Purchase.fromJson)
          .toList();

  @override
  Future<Purchase> get(String purchaseId) async =>
      _one(await _api.get(Endpoints.purchase(purchaseId)));

  @override
  Future<Purchase> createDraft(
    String communityId,
    NewPurchase purchase,
  ) async => _one(
    await _api.post(
      Endpoints.communityPurchases(communityId),
      body: purchase.toJson(),
    ),
  );

  @override
  Future<Purchase> publish(String purchaseId) async =>
      _one(await _api.post(Endpoints.publishPurchase(purchaseId)));

  @override
  Future<Purchase> confirm(String purchaseId) async =>
      _one(await _api.post(Endpoints.confirmPurchase(purchaseId)));

  @override
  Future<Purchase> markReady(String purchaseId, String collectionInfo) async =>
      _one(
        await _api.post(
          Endpoints.readyPurchase(purchaseId),
          body: {'collectionInfo': collectionInfo},
        ),
      );

  @override
  Future<Purchase> complete(String purchaseId) async =>
      _one(await _api.post(Endpoints.completePurchase(purchaseId)));

  @override
  Future<Purchase> cancel(String purchaseId, String reason) async => _one(
    await _api.post(
      Endpoints.cancelPurchase(purchaseId),
      body: {'reason': reason},
    ),
  );
}

class RemoteOrderRepository implements OrderRepository {
  RemoteOrderRepository(this._api);

  final ApiClient _api;

  @override
  Future<Order?> myOrder(String purchaseId) async {
    try {
      final data = await _api.get(Endpoints.myOrder(purchaseId));
      if (data == null || data == '') return null;
      return Order.fromJson(_map(data));
    } on AppException catch (e) {
      if (e.statusCode == 404) return null; // no request yet
      rethrow;
    }
  }

  @override
  Future<Order> submit(String purchaseId, List<OrderLine> lines) async =>
      Order.fromJson(
        _map(
          await _api.put(
            Endpoints.myOrder(purchaseId),
            body: {'lines': lines.map((l) => l.toJson()).toList()},
          ),
        ),
      );

  @override
  Future<void> cancel(String purchaseId) async {
    await _api.delete(Endpoints.myOrder(purchaseId));
  }

  @override
  Future<List<Order>> myOrders() async =>
      _list(await _api.get(Endpoints.myOrders)).map(Order.fromJson).toList();
}
