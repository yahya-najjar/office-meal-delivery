import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/socket_service.dart';
import 'auth_provider.dart';

class DduProvider extends ChangeNotifier {
  final ApiService api;
  final SocketService socket;
  final AuthProvider auth;

  List<OrderingRound> _rounds = [];
  int? _selectedRoundId;
  DduRoundOverview? _overview;
  List<NotificationItem> _notifications = [];
  int _unreadCount = 0;
  NotificationItem? _latestBanner;
  bool _loading = false;
  bool _connected = false;
  String? _error;

  StreamSubscription<SocketEvent>? _eventSub;
  StreamSubscription<bool>? _connSub;
  Timer? _bannerTimer;

  DduProvider({
    required this.api,
    required this.socket,
    required this.auth,
  }) {
    _connected = socket.isConnected;
    _connSub = socket.connectionStream.listen((val) {
      _connected = val;
      notifyListeners();
    });
    _eventSub = socket.events.listen(_handleSocketEvent);
  }

  List<OrderingRound> get rounds => _rounds;
  int? get selectedRoundId => _selectedRoundId;
  DduRoundOverview? get overview => _overview;
  List<NotificationItem> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  NotificationItem? get latestBanner => _latestBanner;
  bool get isLoading => _loading;
  bool get isSocketConnected => _connected;
  String? get error => _error;

  OrderingRound? get openRound {
    for (final r in _rounds) {
      if (r.isOpen) return r;
    }
    return null;
  }

  void dismissBanner() {
    _bannerTimer?.cancel();
    _latestBanner = null;
    notifyListeners();
  }

  void _handleSocketEvent(SocketEvent event) {
    final user = auth.user;
    if (user == null || (!user.isDdu && !user.isAdmin)) return;

    switch (event.name) {
      case 'order:new':
        final notifJson = event.data['notification'] as Map<String, dynamic>?;
        if (notifJson != null) {
          final notif = NotificationItem.fromJson(notifJson);
          _notifications = [notif, ..._notifications];
          _unreadCount += 1;
          _latestBanner = notif;
          _bannerTimer?.cancel();
          _bannerTimer = Timer(const Duration(seconds: 7), () {
            _latestBanner = null;
            notifyListeners();
          });
          NotificationService.notifyNewOrder(
            title: notif.title,
            body: notif.body,
          );
          notifyListeners();
        }
        refreshSelectedRound();
        refreshRounds();
        break;
      case 'payment:updated':
      case 'round:progress_updated':
        refreshSelectedRound();
        refreshRounds();
        break;
      case 'round:updated':
        loadDashboard(keepSelected: false);
        break;
    }
  }

  Future<void> loadDashboard({bool keepSelected = true}) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      await Future.wait([
        refreshRounds(notify: false),
        refreshNotifications(notify: false),
      ]);

      if (_rounds.isEmpty) {
        _selectedRoundId = null;
        _overview = null;
      } else {
        if (!keepSelected ||
            _selectedRoundId == null ||
            !_rounds.any((r) => r.id == _selectedRoundId)) {
          _selectedRoundId = openRound?.id ?? _rounds.first.id;
        }
        await refreshSelectedRound(notify: false);
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> selectRound(int roundId) async {
    _selectedRoundId = roundId;
    _loading = true;
    notifyListeners();
    try {
      await refreshSelectedRound(notify: false);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshRounds({bool notify = true}) async {
    final res = await api.get('/api/rounds');
    final raw = (res['rounds'] as List<dynamic>?) ?? const [];
    _rounds = raw
        .map((e) => OrderingRound.fromJson(e as Map<String, dynamic>))
        .toList();
    if (notify) notifyListeners();
  }

  Future<void> refreshSelectedRound({bool notify = true}) async {
    final rid = _selectedRoundId;
    if (rid == null) return;
    final res = await api.get('/api/ddu/rounds/$rid/overview');
    _overview = DduRoundOverview.fromJson(res);
    if (notify) notifyListeners();
  }

  Future<void> refreshNotifications({bool notify = true}) async {
    final res = await api.get('/api/ddu/notifications');
    final raw = (res['notifications'] as List<dynamic>?) ?? const [];
    _notifications = raw
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
    _unreadCount = (res['unreadCount'] as num?)?.toInt() ?? 0;
    if (notify) notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    await api.patch('/api/ddu/notifications/read-all');
    _unreadCount = 0;
    _notifications = _notifications
        .map(
          (n) => NotificationItem(
            id: n.id,
            roundId: n.roundId,
            orderId: n.orderId,
            title: n.title,
            body: n.body,
            isRead: true,
            createdAt: n.createdAt,
          ),
        )
        .toList();
    notifyListeners();
  }

  Future<void> openNewRound({
    required String title,
    String notes = '',
    bool closeExisting = true,
  }) async {
    final res = await api.post('/api/rounds', {
      'title': title.trim(),
      'notes': notes.trim(),
      'closeExisting': closeExisting,
    });
    final created = OrderingRound.fromJson(res['round'] as Map<String, dynamic>);
    _selectedRoundId = created.id;
    await loadDashboard(keepSelected: true);
  }

  Future<void> updateRoundStatus(int roundId, String status) async {
    await api.patch('/api/rounds/$roundId/status', {'status': status});
    await loadDashboard(keepSelected: true);
  }

  Future<void> toggleItemPrepared({
    required String shopName,
    required String itemName,
    required bool isPrepared,
  }) async {
    final rid = _selectedRoundId;
    if (rid == null) return;
    await api.patch('/api/ddu/rounds/$rid/items-progress', {
      'shopName': shopName,
      'itemName': itemName,
      'isPrepared': isPrepared,
    });
    await refreshSelectedRound();
  }

  Future<void> setUserPayment({
    required int userId,
    required bool isPaid,
  }) async {
    final rid = _selectedRoundId;
    if (rid == null) return;
    await api.patch('/api/ddu/rounds/$rid/users/$userId/payment', {
      'isPaid': isPaid,
    });
    await refreshSelectedRound();
    await refreshRounds();
  }

  Future<void> setDepartmentPayment({
    int? departmentId,
    required String departmentName,
    required bool isPaid,
  }) async {
    final rid = _selectedRoundId;
    if (rid == null) return;
    await api.post('/api/ddu/rounds/$rid/department-payment', {
      'departmentId': departmentId,
      'departmentName': departmentName,
      'isPaid': isPaid,
    });
    await refreshSelectedRound();
    await refreshRounds();
  }

  Future<void> setOrderPayment({
    required int orderId,
    required bool isPaid,
  }) async {
    await api.patch('/api/ddu/orders/$orderId/payment', {'isPaid': isPaid});
    await refreshSelectedRound();
    await refreshRounds();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _eventSub?.cancel();
    _connSub?.cancel();
    super.dispose();
  }
}
