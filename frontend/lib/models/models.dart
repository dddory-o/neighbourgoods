library;

/// Data classes. `fromJson` / `toJson` define the JSON contract with the
/// Spring Boot backend (see docs/API_CONTRACT.md).

class User {
  const User({
    required this.id,
    required this.email,
    required this.displayName,
  });

  final String id;
  final String email;
  final String displayName;

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'].toString(),
    email: json['email'] as String,
    displayName: (json['displayName'] ?? json['email']) as String,
  );
}

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final User user;

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    token: json['token'] as String,
    user: User.fromJson(json['user'] as Map<String, dynamic>),
  );
}

enum CommunityRole { organiser, resident }

class Community {
  const Community({
    required this.id,
    required this.name,
    required this.description,
    required this.role,
    required this.memberCount,
    this.inviteCode,
  });

  final String id;
  final String name;
  final String description;
  final CommunityRole role;
  final int memberCount;

  /// Only sent by the server to organisers.
  final String? inviteCode;

  bool get isOrganiser => role == CommunityRole.organiser;

  factory Community.fromJson(Map<String, dynamic> json) => Community(
    id: json['id'].toString(),
    name: json['name'] as String,
    description: (json['description'] ?? '') as String,
    role: (json['role'] as String?)?.toUpperCase() == 'ORGANISER'
        ? CommunityRole.organiser
        : CommunityRole.resident,
    memberCount: (json['memberCount'] ?? 0) as int,
    inviteCode: json['inviteCode'] as String?,
  );
}

/// Purchase lifecycle, see requirements section 6.6.
enum PurchaseStatus {
  draft('DRAFT', 'Draft'),
  open('OPEN', 'Open for requests'),
  awaitingConfirmation('AWAITING_CONFIRMATION', 'Awaiting confirmation'),
  confirmed('CONFIRMED', 'Confirmed'),
  readyForCollection('READY_FOR_COLLECTION', 'Ready for collection'),
  completed('COMPLETED', 'Completed'),
  unsuccessful('UNSUCCESSFUL', 'Unsuccessful'),
  cancelled('CANCELLED', 'Cancelled');

  const PurchaseStatus(this.code, this.label);

  final String code;
  final String label;

  bool get isTerminal =>
      this == completed || this == unsuccessful || this == cancelled;

  static PurchaseStatus fromCode(String? code) => PurchaseStatus.values
      .firstWhere((s) => s.code == code, orElse: () => PurchaseStatus.draft);
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.packageSize,
    required this.unit,
    required this.priceMinor,
    required this.minQuantity,
    required this.totalQuantity,
  });

  final String id;
  final String name;

  /// e.g. "5" with unit "kg" -> "5 kg per package".
  final String packageSize;
  final String unit;
  final int priceMinor;
  final int minQuantity;

  /// Aggregate over all active orders (FR-09), calculated by the server.
  final int totalQuantity;

  bool get thresholdMet => totalQuantity >= minQuantity;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'].toString(),
    name: json['name'] as String,
    packageSize: (json['packageSize'] ?? '').toString(),
    unit: (json['unit'] ?? '') as String,
    priceMinor: json['priceMinor'] as int,
    minQuantity: json['minQuantity'] as int,
    totalQuantity: (json['totalQuantity'] ?? 0) as int,
  );
}

class Purchase {
  const Purchase({
    required this.id,
    required this.communityId,
    required this.title,
    required this.organiserId,
    required this.organiserName,
    required this.status,
    required this.currency,
    required this.closesAt,
    required this.products,
    this.collectionInfo,
    this.paymentInfo,
    this.cancelReason,
  });

  final String id;
  final String communityId;
  final String title;
  final String organiserId;
  final String organiserName;
  final PurchaseStatus status;
  final String currency;
  final DateTime closesAt;
  final List<Product> products;
  final String? collectionInfo;
  final String? paymentInfo;
  final String? cancelReason;

  /// For display only. The server decides whether a request is accepted
  /// (BR-08), the device clock must not be trusted.
  bool get looksOpen =>
      status == PurchaseStatus.open && closesAt.isAfter(DateTime.now());

  factory Purchase.fromJson(Map<String, dynamic> json) => Purchase(
    id: json['id'].toString(),
    communityId: json['communityId'].toString(),
    title: json['title'] as String,
    organiserId: json['organiserId'].toString(),
    organiserName: (json['organiserName'] ?? '') as String,
    status: PurchaseStatus.fromCode(json['status'] as String?),
    currency: (json['currency'] ?? 'KZT') as String,
    closesAt: DateTime.parse(json['closesAt'] as String),
    products: ((json['products'] ?? []) as List)
        .map((p) => Product.fromJson(p as Map<String, dynamic>))
        .toList(),
    collectionInfo: json['collectionInfo'] as String?,
    paymentInfo: json['paymentInfo'] as String?,
    cancelReason: json['cancelReason'] as String?,
  );
}

/// Input for creating a purchase (organiser).
class NewProduct {
  const NewProduct({
    required this.name,
    required this.packageSize,
    required this.unit,
    required this.priceMinor,
    required this.minQuantity,
  });

  final String name;
  final String packageSize;
  final String unit;
  final int priceMinor;
  final int minQuantity;

  Map<String, dynamic> toJson() => {
    'name': name,
    'packageSize': packageSize,
    'unit': unit,
    'priceMinor': priceMinor,
    'minQuantity': minQuantity,
  };
}

class NewPurchase {
  const NewPurchase({
    required this.title,
    required this.currency,
    required this.closesAt,
    required this.products,
    this.collectionInfo,
    this.paymentInfo,
  });

  final String title;
  final String currency;
  final DateTime closesAt;
  final List<NewProduct> products;
  final String? collectionInfo;
  final String? paymentInfo;

  Map<String, dynamic> toJson() => {
    'title': title,
    'currency': currency,
    'closesAt': closesAt.toUtc().toIso8601String(),
    'products': products.map((p) => p.toJson()).toList(),
    'collectionInfo': collectionInfo,
    'paymentInfo': paymentInfo,
  };
}

enum OrderStatus {
  active('ACTIVE', 'Active'),
  cancelled('CANCELLED', 'Cancelled'),
  readyForCollection('READY_FOR_COLLECTION', 'Ready for collection'),
  collected('COLLECTED', 'Collected');

  const OrderStatus(this.code, this.label);

  final String code;
  final String label;

  static OrderStatus fromCode(String? code) => OrderStatus.values.firstWhere(
    (s) => s.code == code,
    orElse: () => OrderStatus.active,
  );
}

class OrderLine {
  const OrderLine({required this.productId, required this.quantity});

  final String productId;
  final int quantity;

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
    productId: json['productId'].toString(),
    quantity: json['quantity'] as int,
  );

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'quantity': quantity,
  };
}

/// One participation record per user per purchase (BR-03).
class Order {
  const Order({
    required this.id,
    required this.purchaseId,
    required this.purchaseTitle,
    required this.status,
    required this.lines,
    required this.totalMinor,
    required this.currency,
  });

  final String id;
  final String purchaseId;
  final String purchaseTitle;
  final OrderStatus status;
  final List<OrderLine> lines;
  final int totalMinor;
  final String currency;

  int quantityOf(String productId) => lines
      .where((l) => l.productId == productId)
      .fold(0, (sum, l) => sum + l.quantity);

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'].toString(),
    purchaseId: json['purchaseId'].toString(),
    purchaseTitle: (json['purchaseTitle'] ?? '') as String,
    status: OrderStatus.fromCode(json['status'] as String?),
    lines: ((json['lines'] ?? []) as List)
        .map((l) => OrderLine.fromJson(l as Map<String, dynamic>))
        .toList(),
    totalMinor: (json['totalMinor'] ?? 0) as int,
    currency: (json['currency'] ?? 'KZT') as String,
  );
}
