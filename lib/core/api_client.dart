import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'config.dart';

/// Kesalahan dari server; [message] sudah berbahasa Indonesia dan siap
/// ditampilkan ke pemakai.
class ApiError implements Exception {
  ApiError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Klien HTTP dengan token JWT dari secure storage. Body error server
/// `{"error": "..."}` diterjemahkan jadi [ApiError] siap tampil.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'ekpr_token';

  String? _token;

  bool get hasToken => _token != null;

  Future<void> loadToken() async {
    _token = await _storage.read(key: _tokenKey);
  }

  /// Simpan token setelah login/registrasi; terkirim otomatis pada request
  /// berikutnya.
  Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  // Endpoint JSON.

  Future<dynamic> get(String path) => _send('GET', path, null);

  Future<dynamic> post(String path, Object? body) => _send('POST', path, body);

  Future<dynamic> put(String path, Object? body) => _send('PUT', path, body);

  Future<dynamic> patch(String path, Object? body) =>
      _send('PATCH', path, body);

  Future<dynamic> delete(String path) => _send('DELETE', path, null);

  /// Kirim file gambar lewat multipart. [filePaths] memetakan nama field ke
  /// path file di perangkat.
  Future<dynamic> upload(
    String path, {
    required Map<String, String> filePaths,
  }) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBaseUrl$path'))
      ..headers['Authorization'] = 'Bearer $_token';
    for (final entry in filePaths.entries) {
      req.files.add(await http.MultipartFile.fromPath(entry.key, entry.value));
    }
    final streamed = await _http.send(req);
    final res = await http.Response.fromStream(streamed);
    return _decode(res);
  }

  /// Unduh berkas yang butuh header Authorization (foto dokumen/KTP).
  Future<Uint8List> fetchBytes(String path) async {
    final res = await _http.get(
      Uri.parse('$apiBaseUrl$path'),
      headers: {if (_token != null) 'Authorization': 'Bearer $_token'},
    );
    if (res.statusCode != 200) {
      throw ApiError('gagal memuat berkas');
    }
    return res.bodyBytes;
  }

  Future<dynamic> _send(String method, String path, Object? body) async {
    final req = http.Request(method, Uri.parse('$apiBaseUrl$path'))
      ..headers['Content-Type'] = 'application/json'
      ..encoding = utf8
      ..body = body == null ? '' : jsonEncode(body);
    if (_token != null) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    final streamed = await _http.send(req);
    return _decode(await http.Response.fromStream(streamed));
  }

  Future<dynamic> _decode(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return Future.value(null);
      try {
        return Future.value(jsonDecode(res.body));
      } catch (_) {
        return Future.value(res.body);
      }
    }
    String pesan = 'terjadi kesalahan server';
    try {
      final data = jsonDecode(res.body);
      if (data is Map && data['error'] is String) pesan = data['error'];
    } catch (_) {
      // body bukan JSON: pakai pesan default
    }
    throw ApiError(pesan);
  }
}
