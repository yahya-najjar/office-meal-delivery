import 'package:flutter/foundation.dart';
import '../models/models.dart';

class CartEntry {
  final MealItem item;
  final String shopName;
  final double? customPrice;
  int quantity;
  String notes;

  CartEntry({
    required this.item,
    required this.shopName,
    this.customPrice,
    this.quantity = 1,
    this.notes = '',
  });

  String get cartKey => CartProvider.keyFor(item.id, customPrice: customPrice);
  double get effectiveUnitPrice => customPrice ?? item.price;
  double get lineTotal => effectiveUnitPrice * quantity;
}

class CartProvider extends ChangeNotifier {
  final Map<String, CartEntry> _entries = {};

  static String keyFor(int itemId, {double? customPrice}) {
    if (customPrice == null) return '$itemId';
    return '$itemId::${customPrice.toStringAsFixed(2)}';
  }

  List<CartEntry> get entries => _entries.values.toList();
  bool get isEmpty => _entries.isEmpty;

  int get totalItemCount =>
      _entries.values.fold(0, (sum, entry) => sum + entry.quantity);

  double get totalAmount =>
      _entries.values.fold(0.0, (sum, entry) => sum + entry.lineTotal);

  int quantityOf(int itemId, {double? customPrice}) {
    if (customPrice != null) {
      return _entries[keyFor(itemId, customPrice: customPrice)]?.quantity ?? 0;
    }
    return _entries.values
        .where((e) => e.item.id == itemId)
        .fold(0, (sum, e) => sum + e.quantity);
  }

  List<CartEntry> entriesForItem(int itemId) =>
      _entries.values.where((e) => e.item.id == itemId).toList();

  Map<String, List<CartEntry>> get entriesByShop {
    final map = <String, List<CartEntry>>{};
    for (final entry in _entries.values) {
      map.putIfAbsent(entry.shopName, () => []).add(entry);
    }
    return map;
  }

  void increment(MealItem item, {String? shopName, double? customPrice}) {
    final key = keyFor(item.id, customPrice: customPrice);
    final existing = _entries[key];
    if (existing != null) {
      existing.quantity += 1;
    } else {
      _entries[key] = CartEntry(
        item: item,
        shopName: shopName ?? item.shopName,
        customPrice: customPrice,
        quantity: 1,
      );
    }
    notifyListeners();
  }

  void addCustomPriceItem(
    MealItem item, {
    required String shopName,
    required double customPrice,
    int quantity = 1,
  }) {
    final rounded = (customPrice * 100).round() / 100.0;
    final key = keyFor(item.id, customPrice: rounded);
    final existing = _entries[key];
    if (existing != null) {
      existing.quantity += quantity;
    } else {
      _entries[key] = CartEntry(
        item: item,
        shopName: shopName,
        customPrice: rounded,
        quantity: quantity,
      );
    }
    notifyListeners();
  }

  void incrementByKey(String key) {
    final existing = _entries[key];
    if (existing == null) return;
    existing.quantity += 1;
    notifyListeners();
  }

  void decrementByKey(String key) {
    final existing = _entries[key];
    if (existing == null) return;
    if (existing.quantity <= 1) {
      _entries.remove(key);
    } else {
      existing.quantity -= 1;
    }
    notifyListeners();
  }

  void decrement(int itemId, {double? customPrice}) {
    decrementByKey(keyFor(itemId, customPrice: customPrice));
  }

  void removeByKey(String key) {
    if (_entries.remove(key) != null) {
      notifyListeners();
    }
  }

  void clear() {
    if (_entries.isNotEmpty) {
      _entries.clear();
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> toOrderItemsPayload() {
    return _entries.values
        .map(
          (e) => {
            'itemId': e.item.id,
            'quantity': e.quantity,
            if (e.customPrice != null) 'customPrice': e.customPrice,
            if (e.notes.trim().isNotEmpty) 'notes': e.notes.trim(),
          },
        )
        .toList();
  }
}
