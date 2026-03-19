import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../constants/app_constants.dart';

/// Token storage (in-memory for web, persisted elsewhere)
class _TokenStore {
  static String? _token;
  static String? get token => _token;
  static void set(String? t) => _token = t;
}

/// A lightweight auth store accessible anywhere
class AuthStore extends ChangeNotifier {
  AuthStore._();
  static final AuthStore instance = AuthStore._();

  String? _token;
  Map<String, dynamic> _user = {};

  String? get token => _token;
  Map<String, dynamic> get user => _user;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  String get role => _user['role'] as String? ?? '';

  void setAuth(String token, Map<String, dynamic> user) {
    _token = token;
    _user = user;
    _TokenStore.set(token);
    notifyListeners();
  }

  void clear() {
    _token = null;
    _user = {};
    _TokenStore.set(null);
    notifyListeners();
  }
}

/// Singleton Dio client with auth interceptor
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  // Toggle this to point to local wrangler dev server
  static const String _devUrl  = 'http://localhost:8787';
  static const String _prodUrl = AppConstants.apiBaseUrl;

  // Flip to false when deploying to production Cloudflare
  static const bool _useDev = true;

  static String get baseUrl => kDebugMode && _useDev ? _devUrl : _prodUrl;

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  )..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _TokenStore.token;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (e, handler) {
          if (e.response?.statusCode == 401) {
            AuthStore.instance.clear();
          }
          handler.next(e);
        },
      ),
    );

  // ── Auth ──────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _dio.post('/api/auth/login', data: {'email': email, 'password': password});
    return _check(res);
  }

  // ── Stats ─────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getStats() => _get<Map<String, dynamic>>('/api/admin/stats');
  Future<List<dynamic>> getActivity() async {
    final d = await _get<List<dynamic>>('/api/admin/activity');
    return d;
  }

  // ── Chatbot ───────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getChatbotConfig()         => _get<Map<String, dynamic>>('/api/chatbot/config');
  Future<Map<String, dynamic>> putChatbotConfig(Map<String, dynamic> cfg) async {
    final res = await _dio.put('/api/chatbot/config', data: cfg);
    return _check(res);
  }
  Future<Map<String, dynamic>> getChatbotStats()          => _get<Map<String, dynamic>>('/api/chatbot/stats');
  Future<Map<String, dynamic>> sendChat(String message, List<Map<String, String>> history) async {
    final res = await _dio.post('/api/chatbot/chat', data: {'message': message, 'history': history});
    return _check(res);
  }

  // ── Boards ────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> listBoard(String type, {int page = 1, int limit = 20, String? status, String? search}) async {
    final qp = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status != 'all') qp['status'] = status;
    if (search != null && search.isNotEmpty) qp['search'] = search;
    final res = await _dio.get('/api/boards/$type', queryParameters: qp);
    return _check(res);
  }

  Future<Map<String, dynamic>> updateBoard(String type, String id, Map<String, dynamic> data) async {
    final res = await _dio.put('/api/boards/$type/$id', data: data);
    return _check(res);
  }

  Future<void> deleteBoard(String type, String id) async {
    await _dio.delete('/api/boards/$type/$id');
  }

  Future<Map<String, dynamic>> createBoard(String type, Map<String, dynamic> data) async {
    final res = await _dio.post('/api/boards/$type', data: data);
    return _check(res);
  }

  // ── Content / GitHub ──────────────────────────────────────────────────────
  Future<List<dynamic>> listContent() async {
    final d = await _get<List<dynamic>>('/api/content/list');
    return d;
  }

  Future<Map<String, dynamic>> getContent(String path) async {
    final res = await _dio.get('/api/content/get', queryParameters: {'path': path});
    return _check(res);
  }

  Future<Map<String, dynamic>> saveContent({required String path, required String content, required String sha, String? message}) async {
    final res = await _dio.post('/api/content/save', data: {
      'path': path, 'content': content, 'sha': sha,
      'message': message ?? 'Update $path via NextHome Admin',
    });
    return _check(res);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  Future<T> _get<T>(String path) async {
    final res = await _dio.get(path);
    return _check(res) as T;
  }

  dynamic _check(Response res) {
    final body = res.data;
    if (body is Map && body['success'] == true) return body['data'];
    throw Exception(body is Map ? body['message'] : 'API error');
  }
}
