import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/api_client.dart';
import 'core/config.dart';
import 'core/token_storage.dart';
import 'data/mock/mock_backend.dart';
import 'data/remote/remote_repositories.dart';
import 'data/repositories.dart';
import 'models/models.dart';

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => AppConfig.useMock ? MemoryTokenStorage() : SecureTokenStorage(),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(tokenStorageProvider)),
);

final mockBackendProvider = Provider<MockBackend>((ref) => MockBackend());

// ---- repositories: the only place that chooses mock vs. real backend -----

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AppConfig.useMock
      ? MockAuthRepository(ref.watch(mockBackendProvider))
      : RemoteAuthRepository(
          ref.watch(apiClientProvider),
          ref.watch(tokenStorageProvider),
        ),
);

final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) => AppConfig.useMock
      ? MockCommunityRepository(ref.watch(mockBackendProvider))
      : RemoteCommunityRepository(ref.watch(apiClientProvider)),
);

final purchaseRepositoryProvider = Provider<PurchaseRepository>(
  (ref) => AppConfig.useMock
      ? MockPurchaseRepository(ref.watch(mockBackendProvider))
      : RemotePurchaseRepository(ref.watch(apiClientProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => AppConfig.useMock
      ? MockOrderRepository(ref.watch(mockBackendProvider))
      : RemoteOrderRepository(ref.watch(apiClientProvider)),
);

// ---- session ----------------------------------------------------------------

class AuthController extends AsyncNotifier<User?> {
  @override
  Future<User?> build() => ref.read(authRepositoryProvider).restoreSession();

  /// Throws [AppException] on failure so the form can show the message.
  Future<void> login(String email, String password) async {
    final user = await ref.read(authRepositoryProvider).login(email, password);
    state = AsyncData(user);
  }

  Future<void> register(String email, String password, String name) async {
    final user = await ref
        .read(authRepositoryProvider)
        .register(email, password, name);
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, User?>(
  AuthController.new,
);

// ---- data -------------------------------------------------------------------

final communitiesProvider = FutureProvider.autoDispose<List<Community>>(
  (ref) => ref.watch(communityRepositoryProvider).myCommunities(),
);

final purchasesProvider = FutureProvider.autoDispose
    .family<List<Purchase>, String>(
      (ref, communityId) =>
          ref.watch(purchaseRepositoryProvider).list(communityId),
    );

final purchaseProvider = FutureProvider.autoDispose.family<Purchase, String>(
  (ref, id) => ref.watch(purchaseRepositoryProvider).get(id),
);

final myOrderProvider = FutureProvider.autoDispose.family<Order?, String>(
  (ref, purchaseId) => ref.watch(orderRepositoryProvider).myOrder(purchaseId),
);

final myOrdersProvider = FutureProvider.autoDispose<List<Order>>(
  (ref) => ref.watch(orderRepositoryProvider).myOrders(),
);
