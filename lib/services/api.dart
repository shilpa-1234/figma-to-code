import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ── Change to your API base URL ────────────────────────────────────────────────
const String kApiBase = 'http://localhost:3001/api/v1';

// ─────────────────────────────────────────────────────────────────────────────
// SESSION MODEL
// ─────────────────────────────────────────────────────────────────────────────

class GuestSession {
  final String token;
  final String propertyId;
  final String propertyName;
  final String slug;
  final String roomNumber;

  const GuestSession({
    required this.token,
    required this.propertyId,
    required this.propertyName,
    required this.slug,
    required this.roomNumber,
  });

  factory GuestSession.fromJson(Map<String, dynamic> j) => GuestSession(
        token: j['token'] as String,
        propertyId: j['propertyId'] as String,
        propertyName: (j['propertyName'] as String?) ?? 'Hotel',
        slug: j['slug'] as String,
        roomNumber: j['roomNumber'] as String,
      );

  Map<String, dynamic> toJson() => {
        'token': token,
        'propertyId': propertyId,
        'propertyName': propertyName,
        'slug': slug,
        'roomNumber': roomNumber,
      };
}

class SessionStore {
  static const _key = 'guest_session_v2';

  static Future<void> save(GuestSession s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(s.toJson()));
  }

  static Future<GuestSession?> read() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return null;
    try {
      return GuestSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// QR URL PARSER
// Expected format: https://yourdomain.com/g/{slug}/r/{roomNumber}
// ─────────────────────────────────────────────────────────────────────────────

class QrParseResult {
  final String slug;
  final String roomNumber;
  const QrParseResult({required this.slug, required this.roomNumber});
}

QrParseResult? parseRoomQr(String raw) {
  try {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return null;
    // Expected path: /g/{slug}/r/{room}
    final parts = uri.pathSegments;
    // pathSegments for /g/grandhotel/r/101 → ['g','grandhotel','r','101']
    final gIdx = parts.indexOf('g');
    final rIdx = parts.indexOf('r');
    if (gIdx == -1 || rIdx == -1 || rIdx != gIdx + 2) return null;
    final slug = parts[gIdx + 1];
    final room = parts[rIdx + 1];
    if (slug.isEmpty || room.isEmpty) return null;
    return QrParseResult(slug: slug, roomNumber: room);
  } catch (_) {
    return null;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// API SERVICE
// ─────────────────────────────────────────────────────────────────────────────

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

class Api {
  // ── Property ────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getPropertyMeta(String slug) =>
      _getMap('/public/properties/$slug/meta');

  // ── OTP Auth ────────────────────────────────────────────────────────────────
  static Future<void> sendOtp(String propertyId, String mobile) async {
    await _post('/auth/guest/send-otp', {
      'propertyId': propertyId,
      'mobileE164': mobile,
    });
  }

  static Future<String> verifyOtp({
    required String propertyId,
    required String mobile,
    required String otp,
  }) async {
    final res = await _post('/auth/guest/verify-otp', {
      'propertyId': propertyId,
      'mobileE164': mobile,
      'otp': otp,
      'dpdpConsent': true,
      'dpdpConsentVersion': '2023-1',
    });
    final token = res['access_token'] ?? res['token'];
    if (token == null) throw ApiException('No token in response');
    return token as String;
  }

  // ── Menu ────────────────────────────────────────────────────────────────────
  static Future<List<dynamic>> getMenu(String slug) =>
      _getList('/public/properties/$slug/menu');

  // ── Orders ──────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> placeOrder({
    required String token,
    required String propertyId,
    required String roomNumber,
    required List<Map<String, dynamic>> items,
    required String paymentMethod,
  }) =>
      _post(
        '/properties/$propertyId/orders',
        {
          'roomNumber': roomNumber,
          'items': items,
          'paymentMethod': paymentMethod,
          'idempotencyKey':
              '$propertyId-$roomNumber-${DateTime.now().millisecondsSinceEpoch}',
        },
        token: token,
      );

  // ── Feedback ────────────────────────────────────────────────────────────────
  static Future<void> submitFeedback({
    required String token,
    required String roomNumber,
    required String kind,
    required String title,
    required String body,
    int? rating,
    bool shareWithOtherGuests = false,
  }) async {
    await _post(
      '/guest/feedback',
      {
        'roomNumber': roomNumber,
        'kind': kind,
        'title': title,
        'body': body,
        if (rating != null) 'rating': rating,
        'shareWithOtherGuests': shareWithOtherGuests,
      },
      token: token,
    );
  }


  // ── Order History ──────────────────────────────────────────────────────────
  static Future<List<dynamic>> getOrderHistory(String token) =>
      _getList('/guest/orders/history', token: token);

  static Future<Map<String, dynamic>> reorder({
    required String token,
    required String propertyId,
    required String roomNumber,
    required List<Map<String, dynamic>> items,
    String paymentMethod = 'CHARGE_TO_ROOM',
  }) =>
      _post(
        '/properties/$propertyId/orders',
        {
          'roomNumber': roomNumber,
          'items': items,
          'paymentMethod': paymentMethod,
          'idempotencyKey':
              '$propertyId-$roomNumber-${DateTime.now().millisecondsSinceEpoch}',
        },
        token: token,
      );

  static Future<Map<String, dynamic>> getInvoice({
    required String token,
    required String propertyId,
    required String orderId,
  }) =>
      _getMap('/properties/$propertyId/orders/$orderId/invoice', token: token);

  static Future<void> sendInvoiceWhatsApp({
    required String token,
    required String orderId,
  }) async {
    await _post('/guest/orders/$orderId/send-invoice-whatsapp', {},
        token: token);
  }

  static Future<List<dynamic>> getMyFeedbacks(String token) =>
      _getList('/guest/feedback', token: token);

  // ── Internals ────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> _getMap(String path, {String? token}) async {
    final res = await http.get(
        Uri.parse('$kApiBase$path'), headers: _h(token));
    return _map(res);
  }

  static Future<List<dynamic>> _getList(String path, {String? token}) async {
    final res = await http.get(
        Uri.parse('$kApiBase$path'), headers: _h(token));
    return _list(res);
  }

  static Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body,
      {String? token}) async {
    final res = await http.post(Uri.parse('$kApiBase$path'),
        headers: _h(token), body: jsonEncode(body));
    return _map(res);
  }

  static Map<String, String> _h(String? token) => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Map<String, dynamic> _map(http.Response r) {
    if (r.statusCode >= 200 && r.statusCode < 300) {
      if (r.body.isEmpty) return {};
      final d = jsonDecode(r.body);
      return d is Map<String, dynamic> ? d : {'data': d};
    }
    throw ApiException(_err(r), r.statusCode);
  }

  static List<dynamic> _list(http.Response r) {
    if (r.statusCode >= 200 && r.statusCode < 300) {
      if (r.body.isEmpty) return [];
      final d = jsonDecode(r.body);
      return d is List ? d : [];
    }
    throw ApiException(_err(r), r.statusCode);
  }

  static String _err(http.Response r) {
    try {
      final e = jsonDecode(r.body);
      final m = e['message'] ?? e['error'];
      if (m is List) return m.join(', ');
      if (m != null) return m.toString();
    } catch (_) {}
    if (r.body.isNotEmpty && r.body.length < 200) return r.body;
    return 'Request failed (${r.statusCode})';
  }
}
