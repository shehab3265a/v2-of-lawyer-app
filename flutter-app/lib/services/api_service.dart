import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

class ApiService {
  static const _tokenKey = 'auth_jwt_token';
  static const _profileKey = 'cached_lawyer_profile';
  static const _clientsCacheKey = 'cache_clients_json';
  static const _casesCacheKey = 'cache_cases_json';
  static const _appointmentsCacheKey = 'cache_appointments_json';
  static const _pendingOpsKey = 'offline_pending_ops_v1';

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> saveSession(String token, LawyerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  static Future<LawyerProfile?> loadCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null) return null;
    return LawyerProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_profileKey);
    await prefs.remove(_clientsCacheKey);
    await prefs.remove(_casesCacheKey);
    await prefs.remove(_appointmentsCacheKey);
    await prefs.remove(_pendingOpsKey);
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<LawyerProfile> login(String email, String password) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));

    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw ApiException((body['message'] ?? 'فشل تسجيل الدخول').toString(), res.statusCode);
    }
    final profile = LawyerProfile.fromJson(body['lawyer'] as Map<String, dynamic>);
    await saveSession(body['token'].toString(), profile);
    return profile;
  }

  static Future<LawyerProfile> register({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
    String officeName = '',
  }) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'fullName': fullName,
            'email': email,
            'password': password,
            'phone': phone,
            'officeName': officeName,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiException((body['message'] ?? 'فشل إنشاء الحساب').toString(), res.statusCode);
    }
    final profile = LawyerProfile.fromJson(body['lawyer'] as Map<String, dynamic>);
    await saveSession(body['token'].toString(), profile);
    return profile;
  }

  static Future<LawyerProfile> getMe() async {
    final res = await http
        .get(Uri.parse('${ApiConfig.baseUrl}/api/me'), headers: await _authHeaders())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode == 401) throw ApiException('Unauthorized', 401);
    final profile = LawyerProfile.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    return profile;
  }

  static Future<LawyerProfile> updateMe(Map<String, dynamic> payload) async {
    final res = await http
        .put(
          Uri.parse('${ApiConfig.baseUrl}/api/me'),
          headers: await _authHeaders(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw ApiException('تعذر حفظ الإعدادات', res.statusCode);
    }
    final profile = LawyerProfile.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    return profile;
  }

  // ---------------------- Offline Queue + Cached Lists ----------------------

  static Future<int> pendingCount() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingOpsKey);
    if (raw == null) return 0;
    return (jsonDecode(raw) as List).length;
  }

  static Future<void> _enqueueOp(Map<String, dynamic> op) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingOpsKey);
    final list = raw != null ? (jsonDecode(raw) as List).cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
    list.add(op);
    await prefs.setString(_pendingOpsKey, jsonEncode(list));
  }

  static Future<int> syncPending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingOpsKey);
    if (raw == null) return 0;
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    if (list.isEmpty) return 0;

    final remaining = <Map<String, dynamic>>[];
    var synced = 0;

    for (final op in list) {
      try {
        final method = op['method'].toString();
        final path = op['path'].toString();
        final payload = op['body'];
        final uri = Uri.parse('${ApiConfig.baseUrl}$path');
        final headers = await _authHeaders();

        late http.Response res;
        if (method == 'POST') {
          res = await http.post(uri, headers: headers, body: jsonEncode(payload)).timeout(const Duration(seconds: 8));
        } else if (method == 'PUT') {
          res = await http.put(uri, headers: headers, body: jsonEncode(payload)).timeout(const Duration(seconds: 8));
        } else {
          res = await http.delete(uri, headers: headers).timeout(const Duration(seconds: 8));
        }

        if (res.statusCode >= 200 && res.statusCode < 300 || res.statusCode == 404) {
          synced++;
        } else {
          remaining.add(op);
        }
      } catch (_) {
        remaining.add(op);
      }
    }

    await prefs.setString(_pendingOpsKey, jsonEncode(remaining));
    return synced;
  }

  static Future<({List<ClientItem> items, bool fromCache})> fetchClients() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/api/clients'), headers: await _authHeaders())
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 401) throw ApiException('Unauthorized', 401);
      final text = utf8.decode(res.bodyBytes);
      await prefs.setString(_clientsCacheKey, text);
      final list = (jsonDecode(text) as List).cast<Map<String, dynamic>>();
      return (items: list.map(ClientItem.fromJson).toList(), fromCache: false);
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) rethrow;
      final cached = prefs.getString(_clientsCacheKey);
      if (cached != null) {
        final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
        return (items: list.map(ClientItem.fromJson).toList(), fromCache: true);
      }
      rethrow;
    }
  }

  static Future<({List<CaseItem> items, bool fromCache})> fetchCases() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/api/cases'), headers: await _authHeaders())
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 401) throw ApiException('Unauthorized', 401);
      final text = utf8.decode(res.bodyBytes);
      await prefs.setString(_casesCacheKey, text);
      final list = (jsonDecode(text) as List).cast<Map<String, dynamic>>();
      return (items: list.map(CaseItem.fromJson).toList(), fromCache: false);
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) rethrow;
      final cached = prefs.getString(_casesCacheKey);
      if (cached != null) {
        final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
        return (items: list.map(CaseItem.fromJson).toList(), fromCache: true);
      }
      rethrow;
    }
  }

  static Future<({List<AppointmentItem> items, bool fromCache})> fetchAppointments() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/api/appointments'), headers: await _authHeaders())
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 401) throw ApiException('Unauthorized', 401);
      final text = utf8.decode(res.bodyBytes);
      await prefs.setString(_appointmentsCacheKey, text);
      final list = (jsonDecode(text) as List).cast<Map<String, dynamic>>();
      return (items: list.map(AppointmentItem.fromJson).toList(), fromCache: false);
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) rethrow;
      final cached = prefs.getString(_appointmentsCacheKey);
      if (cached != null) {
        final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
        return (items: list.map(AppointmentItem.fromJson).toList(), fromCache: true);
      }
      rethrow;
    }
  }

  static Future<bool> mutate({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) async {
    final headers = await _authHeaders();
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    try {
      late http.Response res;
      if (method == 'POST') {
        res = await http.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 6));
      } else if (method == 'PUT') {
        res = await http.put(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 6));
      } else {
        res = await http.delete(uri, headers: headers).timeout(const Duration(seconds: 6));
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return true;
      }
      final errBody = res.body.isNotEmpty ? jsonDecode(utf8.decode(res.bodyBytes)) : {};
      final msg = errBody is Map && errBody['message'] != null
          ? errBody['message'].toString()
          : 'فشلت العملية (${res.statusCode})';
      throw ApiException(msg, res.statusCode);
    } catch (e) {
      if (e is ApiException) rethrow;
      await _enqueueOp({'method': method, 'path': path, 'body': body ?? {}});
      return false; // queued offline
    }
  }

  static Future<Set<String>> fetchReadAlerts() async {
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/api/notifications/reads'), headers: await _authHeaders())
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final keys = (data['keys'] as List?)?.map((e) => e.toString()).toSet() ?? <String>{};
        return keys;
      }
    } catch (_) {}
    return <String>{};
  }

  static Future<void> markAlertsRead(List<String> keys) async {
    if (keys.isEmpty) return;
    try {
      await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/api/notifications/reads'),
            headers: await _authHeaders(),
            body: jsonEncode({'keys': keys}),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }
}
