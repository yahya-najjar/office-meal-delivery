import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/socket_service.dart';
import 'auth_provider.dart';

class OrderingProvider extends ChangeNotifier {
  final ApiService api;
  final SocketService socket;
  final AuthProvider auth;

  List<ShopModel> _shops = [];
  OrderingRound? _activeRound;
  List<OrderModel> _myOrders = [];
  List<NotificationItem> _notifications = [];
  int _unreadCount = 0;
  NotificationItem? _latestBanner;
  bool _loading = false;
  bool _submitting = false;
  String? _error;
  StreamSubscription<SocketEvent>? _sub;
  Timer? _bannerTimer;

  OrderingProvider({
    required this.api,
    required this.socket,
    required this.auth,
  }) {
    _sub = socket.events.listen(_handleSocketEvent);
  }

  List<ShopModel> get shops => _shops;
  OrderingRound? get activeRound => _activeRound;
  List<OrderModel> get myOrders => _myOrders;
  List<NotificationItem> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  NotificationItem? get latestBanner => _latestBanner;
  bool get isLoading => _loading;
  bool get isSubmitting => _submitting;
  String? get error => _error;

  void dismissBanner() {
    _bannerTimer?.cancel();
    _latestBanner = null;
    notifyListeners();
  }

  void markNotificationsRead() {
    if (_unreadCount > 0) {
      _unreadCount = 0;
      notifyListeners();
    }
  }

  void _pushLiveAlert(NotificationItem notif) {
    _notifications = [
      notif,
      ..._notifications.where((n) => n.id != notif.id),
    ];
    _unreadCount += 1;
    _latestBanner = notif;
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 9), () {
      _latestBanner = null;
      notifyListeners();
    });
    NotificationService.notifyNewOrder(
      title: notif.title,
      body: notif.body,
    );
    notifyListeners();
  }

  void _handleSocketEvent(SocketEvent event) {
    final user = auth.user;
    if (user == null) return;

    switch (event.name) {
      case 'round:updated':
        refreshActiveRound();
        final notifJson = event.data['notification'];
        if (user.isEmployee && notifJson is Map<String, dynamic>) {
          _pushLiveAlert(NotificationItem.fromJson(notifJson));
        }
        break;
      case 'catalog:updated':
        if (event.data['settings'] is Map<String, dynamic>) {
          auth.updateSettings(
            AppSettings.fromJson(event.data['settings'] as Map<String, dynamic>),
          );
        }
        refreshShops();
        break;
      case 'payment:updated':
        refreshMyOrders();
        if (user.isEmployee && event.data['isPaid'] == true) {
          _pushLiveAlert(
            NotificationItem(
              id: DateTime.now().millisecondsSinceEpoch,
              title: 'تم تأكيد الدفع',
              body: 'قام قسم التوصيل بتحديث حالة طلبك إلى مدفوع',
              isRead: false,
              createdAt: DateTime.now().toUtc().toIso8601String(),
            ),
          );
        }
        break;
      case 'order:created':
        refreshMyOrders();
        break;
    }
  }

  Future<void> loadAll() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await Future.wait([
        refreshShops(notify: false),
        refreshActiveRound(notify: false),
        refreshMyOrders(notify: false),
        refreshNotifications(notify: false),
      ]);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshNotifications({bool notify = true}) async {
    try {
      final res = await api.get('/api/notifications/feed');
      final raw = (res['notifications'] as List<dynamic>?) ?? const [];
      _notifications = raw
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (notify) notifyListeners();
    } catch (_) {
      // Non-critical if offline
    }
  }

  Future<void> refreshShops({bool notify = true}) async {
    final res = await api.get('/api/shops?includeItems=true');
    final raw = (res['shops'] as List<dynamic>?) ?? const [];
    _shops = raw
        .map((e) => ShopModel.fromJson(e as Map<String, dynamic>))
        .toList();
    if (notify) notifyListeners();
  }

  Future<void> refreshActiveRound({bool notify = true}) async {
    final res = await api.get('/api/rounds/active');
    final activeRaw = res['activeRound'];
    _activeRound = activeRaw is Map<String, dynamic>
        ? OrderingRound.fromJson(activeRaw)
        : null;
    if (notify) notifyListeners();
  }

  Future<void> refreshMyOrders({bool notify = true}) async {
    final res = await api.get('/api/orders/mine');
    final raw = (res['orders'] as List<dynamic>?) ?? const [];
    _myOrders = raw
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
    if (notify) notifyListeners();
  }

  Future<OrderModel> submitOrder({
    required List<Map<String, dynamic>> items,
    String notes = '',
  }) async {
    _submitting = true;
    _error = null;
    notifyListeners();
    try {
      final res = await api.post('/api/orders', {
        'items': items,
        'notes': notes.trim(),
      });
      final order = OrderModel.fromJson(res['order'] as Map<String, dynamic>);
      await refreshMyOrders(notify: false);
      _submitting = false;
      notifyListeners();
      return order;
    } catch (e) {
      _submitting = false;
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
