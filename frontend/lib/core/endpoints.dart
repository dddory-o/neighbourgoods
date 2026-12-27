/// The only place that knows backend URLs. If the Spring Boot paths change,
/// edit this file and docs/API_CONTRACT.md, nothing else.
class Endpoints {
  static const login = '/api/auth/login';
  static const register = '/api/auth/register';
  static const me = '/api/auth/me';
  static const communities = '/api/communities';
  static const joinCommunity = '/api/communities/join';
  static String communityPurchases(String communityId) =>
      '/api/communities/$communityId/purchases';
  static String purchase(String id) => '/api/purchases/$id';
  static String publishPurchase(String id) => '/api/purchases/$id/publish';
  static String confirmPurchase(String id) => '/api/purchases/$id/confirm';
  static String readyPurchase(String id) => '/api/purchases/$id/ready';
  static String completePurchase(String id) => '/api/purchases/$id/complete';
  static String cancelPurchase(String id) => '/api/purchases/$id/cancel';

  /// GET = my order, PUT = create or replace it, DELETE = cancel it.
  static String myOrder(String purchaseId) =>
      '/api/purchases/$purchaseId/orders/me';
  static const myOrders = '/api/orders/me';
}
