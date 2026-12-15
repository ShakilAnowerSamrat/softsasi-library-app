import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LibraryApiClient {
  static const String baseUrl = 'https://library.softsasi.com';
  static const String _cookieKey = 'softsasi_session_cookie';

  String? _cookieHeader;

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _cookieHeader = prefs.getString(_cookieKey);
  }

  Future<void> _saveCookieFromResponse(http.Response res) async {
    final setCookie = res.headers['set-cookie'];
    if (setCookie == null || setCookie.isEmpty) return;
    final match = RegExp(r'library_session=([^;]+)').firstMatch(setCookie);
    if (match != null) {
      final token = match.group(1)!;
      final prefs = await SharedPreferences.getInstance();
      if (token.isEmpty) {
        _cookieHeader = null;
        await prefs.remove(_cookieKey);
      } else {
        _cookieHeader = 'library_session=$token';
        await prefs.setString(_cookieKey, _cookieHeader!);
      }
    }
  }

  Map<String, String> _headers() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_cookieHeader != null && _cookieHeader!.isNotEmpty) 'Cookie': _cookieHeader!,
    };
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final res = await http
        .post(Uri.parse('$baseUrl$path'), headers: _headers(), body: jsonEncode(body))
        .timeout(const Duration(seconds: 25));
    await _saveCookieFromResponse(res);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) async {
    final res = await http
        .patch(Uri.parse('$baseUrl$path'), headers: _headers(), body: jsonEncode(body))
        .timeout(const Duration(seconds: 25));
    await _saveCookieFromResponse(res);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> get(String path) async {
    final res = await http
        .get(Uri.parse('$baseUrl$path'), headers: _headers())
        .timeout(const Duration(seconds: 25));
    await _saveCookieFromResponse(res);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static String? extractError(Map<String, dynamic> res) {
    final err = res['error'];
    if (err == null) return null;
    if (err is String) return err;
    if (err is Map) return err['message']?.toString() ?? err.toString();
    return err.toString();
  }

  Future<Map<String, dynamic>?> getCurrentUser() async {
    try {
      final res = await get('/api/auth/user');
      final u = res['data']?['user'];
      if (u == null) return null;
      final id = u['id'] as String;
      final rows = await queryDb(
        table: 'users',
        op: 'select',
        filters: [
          {'type': 'eq', 'col': 'id', 'val': id}
        ],
        single: true,
      );
      if (rows['data'] is Map<String, dynamic>) {
        return rows['data'] as Map<String, dynamic>;
      }
      return {
        'id': id,
        'email': u['email'],
        'name': u['user_metadata']?['name'] ?? u['email'],
        'role': u['user_metadata']?['role'] ?? 'member',
        'phone': u['user_metadata']?['phone'],
        'avatar_url': u['user_metadata']?['avatar_url'],
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await post('/api/auth/logout', {});
    } catch (_) {}
    _cookieHeader = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cookieKey);
  }

  Future<Map<String, dynamic>> queryDb({
    required String table,
    String op = 'select',
    String columns = '*',
    List<Map<String, dynamic>>? filters,
    List<Map<String, dynamic>>? order,
    int? limit,
    bool single = false,
    bool head = false,
    String? count,
    Map<String, dynamic>? values,
  }) {
    return post('/api/db', {
      'table': table,
      'op': op,
      'columns': columns,
      if (filters != null) 'filters': filters,
      if (order != null) 'order': order,
      if (limit != null) 'limit': limit,
      if (single) 'single': true,
      if (head) 'head': true,
      if (count != null) 'count': count,
      if (values != null) 'values': values,
    });
  }

  static bool isStaffRole(Map<String, dynamic>? user) {
    final role = user?['role']?.toString();
    return role == 'admin' || role == 'manager';
  }

  static bool isAdminRole(Map<String, dynamic>? user) {
    return user?['role']?.toString() == 'admin';
  }

  static String resolveMediaUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return '$baseUrl/images/default-avatar.webp';
    }
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return '$baseUrl${raw.startsWith('/') ? raw : '/$raw'}';
  }
}
