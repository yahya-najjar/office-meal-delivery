import 'package:flutter/foundation.dart';
import '../models/models.dart';

class CartEntry {
  final MealItem item;
  final String shopName;
  int quantity;
  String notes;

  CartEntry({
    required this.item,
    required this.shopName,
    this.quantity = 1,
    this.notes = '',
  });

  double get lineTotal => item.price * quantity;
}

class CartProvider extends ChangeNotifier {
  final Map<int, CartEntry> _entries = {};

  List<CartEntry> get entries => _entries.values.toList();
  bool get isEmpty => _entries.isEmpty;

  int get totalItemCount =>
      _entries.values.fold(0, (sum, entry) => sum + entry.quantity);

  double get totalAmount =>
      _entries.values.fold(0.0, (sum, entry) => sum + entry.lineTotal);

  int quantityOf(int itemId) => _entries[itemId]?.quantity ?? 0;

  Map<String, List<CartEntry>> get entriesByShop {
    final map = <String, List<CartEntry>>{};
    for (final entry in _entries.values) {
      map.putIfAbsent(entry.shopName, () => []).add(entry);
    }
    return map;
  }

  void increment(MealItem item, {String? shopName}) {
    final existing = _entries[item.id];
    if (existing != null) {
      existing.quantity += 1;
    } else {
      _entries[item.id] = CartEntry(
        item: item,
        shopName: shopName ?? item.shopName,
        quantity: 1,
      );
    }
    notifyListeners();
  }

  void decrement(int itemId) {
    final existing = _entries[itemId];
    if (existing == null) return;
    if (existing.quantity <= 1) {
      _entries.remove(itemId);
    } else {
      existing.quantity -= 1;
    }
    notifyListeners();
  }

  void remove(int itemId) {
    if (_entries.remove(itemId) != null) {
      notifyListeners();
    }
  }

  void setItemNotes(int itemId, String notes) {
    final existing = _entries[itemId];
    if (existing != null) {
      existing.notes = notes;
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
            if (e.notes.trim().isNotEmpty) 'notes': e.notes.trim(),
          },
        )
        .toList();
  }
}
