import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';

class AuthProvider extends ChangeNotifier {
  static const _kTokenKey = 'meal_delivery_token';
  static const _kServerUrlKey = 'meal_delivery_server_url';

  final ApiService api;
  final SocketService socket;

  AppUser? _user;
  AppSettings _settings = const AppSettings();
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  AuthProvider({required this.api, required this.socket});

  AppUser? get user => _user;
  AppSettings get settings => _settings;
  bool get isInitialized => _initialized;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _loading;
  String? get error => _error;
  String get serverUrl => api.baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kServerUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      api.setBaseUrl(savedUrl);
    }

    // Fetch public app settings if reachable
    try {
      final res = await api.get('/api/settings');
      _settings = AppSettings.fromJson(res['settings'] as Map<String, dynamic>?);
    } catch (_) {
      // Server might not be configured yet
    }

    final savedToken = prefs.getString(_kTokenKey);
    if (savedToken != null && savedToken.isNotEmpty) {
      api.setToken(savedToken);
      try {
        final res = await api.get('/api/auth/me');
        _user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
        _settings = AppSettings.fromJson(res['settings'] as Map<String, dynamic>?);
        socket.connect(baseUrl: api.baseUrl, token: savedToken);
      } catch (_) {
        api.setToken(null);
        await prefs.remove(_kTokenKey);
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    api.setBaseUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrlKey, api.baseUrl);
    try {
      final res = await api.get('/api/settings');
      _settings = AppSettings.fromJson(res['settings'] as Map<String, dynamic>?);
    } catch (_) {}
    notifyListeners();
  }

  void updateSettings(AppSettings newSettings) {
    _settings = newSettings;
    notifyListeners();
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await api.post('/api/auth/login', {
        'username': username.trim(),
        'password': password,
      });

      final token = res['token'] as String;
      _user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
      _settings = AppSettings.fromJson(res['settings'] as Map<String, dynamic>?);

      api.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTokenKey, token);

      socket.connect(baseUrl: api.baseUrl, token: token);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    socket.disconnect();
    api.setToken(null);
    _user = null;
    _error = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    notifyListeners();
  }
}
