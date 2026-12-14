class AppSettings {
  final String appName;
  final String currency;

  const AppSettings({
    this.appName = 'Office Meal Delivery',
    this.currency = '\$',
  });

  factory AppSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AppSettings();
    return AppSettings(
      appName: (json['appName'] ?? 'Office Meal Delivery').toString(),
      currency: (json['currency'] ?? '\$').toString(),
    );
  }

  String formatPrice(num amount) {
    final numStr = (amount % 1 == 0)
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    final trimmed = currency.trim();
    if (trimmed == '\$' || trimmed == '€' || trimmed == '£') {
      return '$trimmed$numStr';
    }
    return '$numStr $trimmed';
  }
}

class AppUser {
  final int id;
  final String username;
  final String fullName;
  final String role; // 'employee', 'ddu', 'admin'
  final int? departmentId;
  final String? departmentName;
  final bool isActive;

  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.departmentId,
    this.departmentName,
    this.isActive = true,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as num).toInt(),
      username: (json['username'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      role: (json['role'] ?? 'employee').toString(),
      departmentId: json['departmentId'] != null
          ? (json['departmentId'] as num).toInt()
          : null,
      departmentName: json['departmentName']?.toString(),
      isActive: json['isActive'] ?? true,
    );
  }

  bool get isAdmin => role == 'admin';
  bool get isDdu => role == 'ddu';
  bool get isEmployee => role == 'employee';
}

class DepartmentModel {
  final int id;
  final String name;
  final String description;
  final int userCount;

  const DepartmentModel({
    required this.id,
    required this.name,
    this.description = '',
    this.userCount = 0,
  });

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    return DepartmentModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      userCount: (json['userCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class MealItem {
  final int id;
  final int shopId;
  final String shopName;
  final String name;
  final String description;
  final double price;
  final bool isCustomPrice;
  final String category;
  final bool isAvailable;

  const MealItem({
    required this.id,
    required this.shopId,
    this.shopName = '',
    required this.name,
    this.description = '',
    required this.price,
    this.isCustomPrice = false,
    this.category = 'Main',
    this.isAvailable = true,
  });

  factory MealItem.fromJson(Map<String, dynamic> json, {String shopName = ''}) {
    return MealItem(
      id: (json['id'] as num).toInt(),
      shopId: (json['shopId'] as num).toInt(),
      shopName: shopName.isNotEmpty
          ? shopName
          : (json['shopName'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      isCustomPrice: json['isCustomPrice'] ?? false,
      category: (json['category'] ?? 'Main').toString(),
      isAvailable: json['isAvailable'] ?? true,
    );
  }
}

class ShopModel {
  final int id;
  final String name;
  final String description;
  final String category;
  final String phone;
  final String icon;
  final bool isActive;
  final int itemCount;
  final List<MealItem> items;

  const ShopModel({
    required this.id,
    required this.name,
    this.description = '',
    this.category = 'Restaurant',
    this.phone = '',
    this.icon = 'restaurant',
    this.isActive = true,
    this.itemCount = 0,
    this.items = const [],
  });

  factory ShopModel.fromJson(Map<String, dynamic> json) {
    final shopName = (json['name'] ?? '').toString();
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    final parsedItems = rawItems
        .map((e) => MealItem.fromJson(e as Map<String, dynamic>, shopName: shopName))
        .toList();
    return ShopModel(
      id: (json['id'] as num).toInt(),
      name: shopName,
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? 'Restaurant').toString(),
      phone: (json['phone'] ?? '').toString(),
      icon: (json['icon'] ?? 'restaurant').toString(),
      isActive: json['isActive'] ?? true,
      itemCount: (json['itemCount'] as num?)?.toInt() ?? parsedItems.length,
      items: parsedItems,
    );
  }
}

class OrderingRound {
  final int id;
  final String title;
  final String status; // 'open', 'closed', 'completed'
  final String? openedByName;
  final String openedAt;
  final String? closedAt;
  final String? completedAt;
  final String notes;
  final int orderCount;
  final double totalAmount;
  final double paidAmount;

  const OrderingRound({
    required this.id,
    required this.title,
    required this.status,
    this.openedByName,
    required this.openedAt,
    this.closedAt,
    this.completedAt,
    this.notes = '',
    this.orderCount = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
  });

  factory OrderingRound.fromJson(Map<String, dynamic> json) {
    return OrderingRound(
      id: (json['id'] as num).toInt(),
      title: (json['title'] ?? '').toString(),
      status: (json['status'] ?? 'closed').toString(),
      openedByName: json['openedByName']?.toString(),
      openedAt: (json['openedAt'] ?? '').toString(),
      closedAt: json['closedAt']?.toString(),
      completedAt: json['completedAt']?.toString(),
      notes: (json['notes'] ?? '').toString(),
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
    );
  }

  bool get isOpen => status == 'open';
  bool get isClosed => status == 'closed';
  bool get isCompleted => status == 'completed';
}

class OrderLineItem {
  final int id;
  final int? shopId;
  final String shopName;
  final int? itemId;
  final String itemName;
  final double unitPrice;
  final int quantity;
  final double lineTotal;
  final String notes;

  const OrderLineItem({
    required this.id,
    this.shopId,
    required this.shopName,
    this.itemId,
    required this.itemName,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
    this.notes = '',
  });

  factory OrderLineItem.fromJson(Map<String, dynamic> json) {
    return OrderLineItem(
      id: (json['id'] as num).toInt(),
      shopId: json['shopId'] != null ? (json['shopId'] as num).toInt() : null,
      shopName: (json['shopName'] ?? '').toString(),
      itemId: json['itemId'] != null ? (json['itemId'] as num).toInt() : null,
      itemName: (json['itemName'] ?? '').toString(),
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0,
      notes: (json['notes'] ?? '').toString(),
    );
  }
}

class OrderModel {
  final int id;
  final int roundId;
  final String? roundTitle;
  final String? roundStatus;
  final int userId;
  final String userName;
  final String username;
  final int? departmentId;
  final String departmentName;
  final double totalAmount;
  final bool isPaid;
  final String? paidAt;
  final String notes;
  final String createdAt;
  final List<OrderLineItem> items;

  const OrderModel({
    required this.id,
    required this.roundId,
    this.roundTitle,
    this.roundStatus,
    required this.userId,
    this.userName = '',
    this.username = '',
    this.departmentId,
    required this.departmentName,
    required this.totalAmount,
    required this.isPaid,
    this.paidAt,
    this.notes = '',
    required this.createdAt,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    return OrderModel(
      id: (json['id'] as num).toInt(),
      roundId: (json['roundId'] as num).toInt(),
      roundTitle: json['roundTitle']?.toString(),
      roundStatus: json['roundStatus']?.toString(),
      userId: (json['userId'] as num).toInt(),
      userName: (json['userName'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      departmentId: json['departmentId'] != null
          ? (json['departmentId'] as num).toInt()
          : null,
      departmentName: (json['departmentName'] ?? '').toString(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      isPaid: json['isPaid'] ?? false,
      paidAt: json['paidAt']?.toString(),
      notes: (json['notes'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      items: rawItems
          .map((e) => OrderLineItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  int get totalItemCount => items.fold(0, (sum, i) => sum + i.quantity);
}

class AggregatedItemBreakdown {
  final int orderId;
  final String departmentName;
  final String userName;
  final int quantity;
  final String notes;

  const AggregatedItemBreakdown({
    required this.orderId,
    required this.departmentName,
    required this.userName,
    required this.quantity,
    this.notes = '',
  });

  factory AggregatedItemBreakdown.fromJson(Map<String, dynamic> json) {
    return AggregatedItemBreakdown(
      orderId: (json['orderId'] as num).toInt(),
      departmentName: (json['departmentName'] ?? '').toString(),
      userName: (json['userName'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      notes: (json['notes'] ?? '').toString(),
    );
  }
}

class AggregatedItem {
  final int? shopId;
  final String shopName;
  final int? itemId;
  final String itemName;
  final int totalQuantity;
  final double totalAmount;
  final double unitPrice;
  final bool isPrepared;
  final List<AggregatedItemBreakdown> breakdown;

  const AggregatedItem({
    this.shopId,
    required this.shopName,
    this.itemId,
    required this.itemName,
    required this.totalQuantity,
    required this.totalAmount,
    required this.unitPrice,
    required this.isPrepared,
    this.breakdown = const [],
  });

  factory AggregatedItem.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = (json['breakdown'] as List<dynamic>?) ?? const [];
    return AggregatedItem(
      shopId: json['shopId'] != null ? (json['shopId'] as num).toInt() : null,
      shopName: (json['shopName'] ?? '').toString(),
      itemId: json['itemId'] != null ? (json['itemId'] as num).toInt() : null,
      itemName: (json['itemName'] ?? '').toString(),
      totalQuantity: (json['totalQuantity'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      isPrepared: json['isPrepared'] ?? false,
      breakdown: rawBreakdown
          .map((e) => AggregatedItemBreakdown.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ShopAggregatedGroup {
  final int? shopId;
  final String shopName;
  final String shopPhone;
  final String shopIcon;
  final int totalQuantity;
  final double totalAmount;
  final int itemCount;
  final int preparedCount;
  final List<AggregatedItem> items;

  const ShopAggregatedGroup({
    this.shopId,
    required this.shopName,
    this.shopPhone = '',
    this.shopIcon = 'restaurant',
    required this.totalQuantity,
    required this.totalAmount,
    required this.itemCount,
    required this.preparedCount,
    this.items = const [],
  });

  factory ShopAggregatedGroup.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    return ShopAggregatedGroup(
      shopId: json['shopId'] != null ? (json['shopId'] as num).toInt() : null,
      shopName: (json['shopName'] ?? '').toString(),
      shopPhone: (json['shopPhone'] ?? '').toString(),
      shopIcon: (json['shopIcon'] ?? 'restaurant').toString(),
      totalQuantity: (json['totalQuantity'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
      preparedCount: (json['preparedCount'] as num?)?.toInt() ?? 0,
      items: rawItems
          .map((e) => AggregatedItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DepartmentUserSummary {
  final int userId;
  final String fullName;
  final String username;
  final double totalAmount;
  final double paidAmount;
  final double unpaidAmount;
  final int orderCount;
  final bool isPaid;
  final List<OrderModel> orders;

  const DepartmentUserSummary({
    required this.userId,
    required this.fullName,
    required this.username,
    required this.totalAmount,
    required this.paidAmount,
    required this.unpaidAmount,
    required this.orderCount,
    required this.isPaid,
    this.orders = const [],
  });

  factory DepartmentUserSummary.fromJson(Map<String, dynamic> json) {
    final rawOrders = (json['orders'] as List<dynamic>?) ?? const [];
    return DepartmentUserSummary(
      userId: (json['userId'] as num).toInt(),
      fullName: (json['fullName'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
      unpaidAmount: (json['unpaidAmount'] as num?)?.toDouble() ?? 0,
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
      isPaid: json['isPaid'] ?? false,
      orders: rawOrders
          .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DepartmentOrderSummary {
  final int? departmentId;
  final String departmentName;
  final int totalUsers;
  final int paidUsers;
  final int unpaidUsers;
  final int totalOrders;
  final double totalAmount;
  final double paidAmount;
  final double unpaidAmount;
  final String paymentStatus; // 'full_paid' | 'not_full_paid'
  final List<DepartmentUserSummary> users;

  const DepartmentOrderSummary({
    this.departmentId,
    required this.departmentName,
    required this.totalUsers,
    required this.paidUsers,
    required this.unpaidUsers,
    required this.totalOrders,
    required this.totalAmount,
    required this.paidAmount,
    required this.unpaidAmount,
    required this.paymentStatus,
    this.users = const [],
  });

  factory DepartmentOrderSummary.fromJson(Map<String, dynamic> json) {
    final rawUsers = (json['users'] as List<dynamic>?) ?? const [];
    return DepartmentOrderSummary(
      departmentId: json['departmentId'] != null
          ? (json['departmentId'] as num).toInt()
          : null,
      departmentName: (json['departmentName'] ?? '').toString(),
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      paidUsers: (json['paidUsers'] as num?)?.toInt() ?? 0,
      unpaidUsers: (json['unpaidUsers'] as num?)?.toInt() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
      unpaidAmount: (json['unpaidAmount'] as num?)?.toDouble() ?? 0,
      paymentStatus: (json['paymentStatus'] ?? 'not_full_paid').toString(),
      users: rawUsers
          .map((e) => DepartmentUserSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get isFullPaid => paymentStatus == 'full_paid';
}

class RoundTotals {
  final int totalOrders;
  final int totalItems;
  final double totalAmount;
  final double paidAmount;
  final double unpaidAmount;
  final int departmentCount;
  final int fullPaidDepartments;
  final int notFullPaidDepartments;

  const RoundTotals({
    this.totalOrders = 0,
    this.totalItems = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.unpaidAmount = 0,
    this.departmentCount = 0,
    this.fullPaidDepartments = 0,
    this.notFullPaidDepartments = 0,
  });

  factory RoundTotals.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const RoundTotals();
    return RoundTotals(
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      totalItems: (json['totalItems'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
      unpaidAmount: (json['unpaidAmount'] as num?)?.toDouble() ?? 0,
      departmentCount: (json['departmentCount'] as num?)?.toInt() ?? 0,
      fullPaidDepartments: (json['fullPaidDepartments'] as num?)?.toInt() ?? 0,
      notFullPaidDepartments:
          (json['notFullPaidDepartments'] as num?)?.toInt() ?? 0,
    );
  }
}

class DduRoundOverview {
  final OrderingRound round;
  final RoundTotals totals;
  final List<AggregatedItem> allItems;
  final List<ShopAggregatedGroup> byShop;
  final List<DepartmentOrderSummary> departments;
  final List<OrderModel> orders;

  const DduRoundOverview({
    required this.round,
    required this.totals,
    required this.allItems,
    required this.byShop,
    required this.departments,
    required this.orders,
  });

  factory DduRoundOverview.fromJson(Map<String, dynamic> json) {
    final itemsSummary =
        (json['itemsSummary'] as Map<String, dynamic>?) ?? const {};
    final allItemsRaw = (itemsSummary['allItems'] as List<dynamic>?) ?? const [];
    final byShopRaw = (itemsSummary['byShop'] as List<dynamic>?) ?? const [];
    final deptsRaw = (json['departments'] as List<dynamic>?) ?? const [];
    final ordersRaw = (json['orders'] as List<dynamic>?) ?? const [];

    return DduRoundOverview(
      round: OrderingRound.fromJson(json['round'] as Map<String, dynamic>),
      totals: RoundTotals.fromJson(json['totals'] as Map<String, dynamic>?),
      allItems: allItemsRaw
          .map((e) => AggregatedItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      byShop: byShopRaw
          .map((e) => ShopAggregatedGroup.fromJson(e as Map<String, dynamic>))
          .toList(),
      departments: deptsRaw
          .map((e) => DepartmentOrderSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      orders: ordersRaw
          .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class NotificationItem {
  final int id;
  final int? roundId;
  final int? orderId;
  final String title;
  final String body;
  final bool isRead;
  final String createdAt;

  const NotificationItem({
    required this.id,
    this.roundId,
    this.orderId,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: (json['id'] as num).toInt(),
      roundId: json['roundId'] != null ? (json['roundId'] as num).toInt() : null,
      orderId: json['orderId'] != null ? (json['orderId'] as num).toInt() : null,
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      isRead: json['isRead'] ?? false,
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}
