import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/berita_model.dart';
import '../models/bukti_model.dart';
import '../models/dashboard_model.dart';
import '../models/kategori_model.dart';
import '../models/laporan_model.dart';
import '../models/upload_file_data.dart';
import '../models/user_model.dart';

/// Exception terstruktur untuk seluruh respons error REST API maupun jaringan.
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, dynamic>? fieldErrors;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.fieldErrors,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isConflict => statusCode == 409;
  bool get isValidationError => statusCode == 422;
  bool get isNetworkError => statusCode == 0;

  @override
  String toString() => message;
}

/// Layanan tunggal komunikasi HTTP & manajemen token lokal untuk Anpundung.
class ApiService {
  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name';
  static const String _userEmailKey = 'user_email';
  static const String _userRoleKey = 'user_role';
  static const String _savedBeritaKey = 'saved_berita_list';

  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String?> getToken() async {
    final prefs = await _prefs;
    final token = prefs.getString(_tokenKey);
    return (token == null || token.isEmpty) ? null : token;
  }

  Future<UserModel?> getSavedUser() async {
    final prefs = await _prefs;
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) return null;
    return UserModel(
      id: prefs.getInt(_userIdKey) ?? 0,
      name: prefs.getString(_userNameKey) ?? 'Warga Bandung',
      email: prefs.getString(_userEmailKey) ?? '',
      role: prefs.getString(_userRoleKey) ?? 'user',
      token: token,
    );
  }

  Future<void> _saveSession(UserModel user) async {
    final prefs = await _prefs;
    if (user.token.isNotEmpty) {
      await prefs.setString(_tokenKey, user.token);
    }
    await prefs.setInt(_userIdKey, user.id);
    await prefs.setString(_userNameKey, user.name);
    await prefs.setString(_userEmailKey, user.email);
    await prefs.setString(_userRoleKey, user.role);
  }

  Future<void> clearSession() async {
    final prefs = await _prefs;
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userRoleKey);
  }

  Future<Map<String, String>> _buildHeaders({
    bool withAuth = true,
    bool jsonBody = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    if (withAuth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> _executeJson(
    Future<http.Response> Function() requestFn, {
    bool clearTokenOn401 = false,
  }) async {
    try {
      final response = await requestFn().timeout(ApiConfig.timeout);
      return await _decodeResponse(response, clearTokenOn401: clearTokenOn401);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        message: 'Koneksi ke server timeout. Pastikan server Laravel berjalan.',
      );
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server (${ApiConfig.host}).',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Gagal menghubungi server. Periksa koneksi Anda.',
      );
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Terjadi kesalahan: $e');
    }
  }

  Future<Map<String, dynamic>> _decodeResponse(
    http.Response response, {
    bool clearTokenOn401 = false,
  }) async {
    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      final raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (response.statusCode == 401 && clearTokenOn401) {
      await clearSession();
    }

    final message = _extractErrorMessage(decoded, response.statusCode);
    final errors = decoded['errors'] is Map<String, dynamic>
        ? decoded['errors'] as Map<String, dynamic>
        : null;

    throw ApiException(
      statusCode: response.statusCode,
      message: message,
      fieldErrors: errors,
    );
  }

  String _extractErrorMessage(Map<String, dynamic> body, int statusCode) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final firstVal = errors.values.first;
      if (firstVal is List && firstVal.isNotEmpty) {
        return firstVal.first.toString();
      }
      return firstVal.toString();
    }

    final msg = body['message']?.toString();
    if (msg != null && msg.trim().isNotEmpty) {
      return msg;
    }

    return switch (statusCode) {
      401 => 'Sesi berakhir atau belum login. Silakan masuk terlebih dahulu.',
      403 => 'Anda tidak memiliki hak akses untuk tindakan ini.',
      404 => 'Data tidak ditemukan pada server.',
      409 => 'Data masih digunakan relasi lain dan tidak bisa dihapus.',
      422 => 'Data masukan tidak valid.',
      _ => 'Terjadi kesalahan server ($statusCode).',
    };
  }

  // ==================== AUTH & PROFILE ====================

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final headers = await _buildHeaders(withAuth: false);
    final decoded = await _executeJson(
      () => _client.post(
        Uri.parse(ApiConfig.login),
        headers: headers,
        body: jsonEncode({'email': email.trim(), 'password': password}),
      ),
    );

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Format respons login tidak valid.',
      );
    }

    final user = UserModel.fromJson(data);
    await _saveSession(user);
    return user;
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final headers = await _buildHeaders(withAuth: false);
    final decoded = await _executeJson(
      () => _client.post(
        Uri.parse(ApiConfig.register),
        headers: headers,
        body: jsonEncode({
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        }),
      ),
    );

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Format respons registrasi tidak valid.',
      );
    }

    final user = UserModel.fromJson(data);
    await _saveSession(user);
    return user;
  }

  Future<void> logout() async {
    final headers = await _buildHeaders(withAuth: true);
    try {
      await _executeJson(
        () => _client.post(Uri.parse(ApiConfig.logout), headers: headers),
      );
    } finally {
      await clearSession();
    }
  }

  Future<UserModel> getProfile() async {
    final headers = await _buildHeaders(withAuth: true);
    final currentToken = await getToken() ?? '';
    final decoded = await _executeJson(
      () => _client.get(Uri.parse(ApiConfig.profile), headers: headers),
      clearTokenOn401: true,
    );

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Format data profil tidak sesuai.',
      );
    }

    final user = UserModel.fromJson(data, fallbackToken: currentToken);
    await _saveSession(user);
    return user;
  }

  Future<UserModel> updateProfile({
    required String name,
    String? password,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final currentToken = await getToken() ?? '';
    final payload = <String, dynamic>{'name': name.trim()};
    if (password != null && password.isNotEmpty) {
      payload['password'] = password;
    }

    final decoded = await _executeJson(
      () => _client.post(
        Uri.parse(ApiConfig.profile),
        headers: headers,
        body: jsonEncode(payload),
      ),
      clearTokenOn401: true,
    );

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Format respons pembaruan profil tidak sesuai.',
      );
    }

    final user = UserModel.fromJson(data, fallbackToken: currentToken);
    await _saveSession(user);
    return user;
  }

  // ==================== DASHBOARD, BERITA, KONTAK ====================

  Future<DashboardStats> getDashboardStats() async {
    final headers = await _buildHeaders(withAuth: true);
    final decoded = await _executeJson(
      () => _client.get(Uri.parse(ApiConfig.dashboard), headers: headers),
    );
    final data = decoded['data'];
    if (data is Map<String, dynamic>) {
      return DashboardStats.fromJson(data);
    }
    return const DashboardStats(
      totalLaporan: 0,
      statusPending: 0,
      statusProses: 0,
      statusSelesai: 0,
    );
  }

  Future<List<BeritaModel>> getBerita({int page = 1}) async {
    final headers = await _buildHeaders(withAuth: false);
    final decoded = await _executeJson(
      () => _client.get(
        Uri.parse('${ApiConfig.berita}?page=$page'),
        headers: headers,
      ),
    );

    final data = decoded['data'];
    List<dynamic> rawList = const [];
    if (data is Map<String, dynamic> && data['data'] is List) {
      rawList = data['data'] as List<dynamic>;
    } else if (data is List) {
      rawList = data;
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(BeritaModel.fromJson)
        .toList();
  }

  Future<BeritaModel> getBeritaDetail(String key) async {
    final headers = await _buildHeaders(withAuth: false);
    final decoded = await _executeJson(
      () => _client.get(Uri.parse('${ApiConfig.berita}/$key'), headers: headers),
    );
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 404,
        message: 'Detail berita tidak ditemukan.',
      );
    }
    return BeritaModel.fromJson(data);
  }

  Future<List<BeritaModel>> getSavedBerita() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_savedBeritaKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(BeritaModel.fromJson)
        .toList();
  }

  Future<void> saveSavedBerita(List<BeritaModel> list) async {
    final prefs = await _prefs;
    await prefs.setString(
      _savedBeritaKey,
      jsonEncode(list.map((e) => e.toMap()).toList()),
    );
  }

  Future<void> sendKontak({
    required String nama,
    required String email,
    required String subject,
    required String message,
  }) async {
    final headers = await _buildHeaders(withAuth: false);
    await _executeJson(
      () => _client.post(
        Uri.parse(ApiConfig.kontak),
        headers: headers,
        body: jsonEncode({
          'nama': nama.trim(),
          'email': email.trim(),
          'subject': subject.trim(),
          'message': message.trim(),
        }),
      ),
    );
  }

  // ==================== KATEGORI CRUD (RELASI 1-TO-MANY) ====================

  Future<List<KategoriModel>> getKategoris() async {
    final headers = await _buildHeaders(withAuth: true);
    final decoded = await _executeJson(
      () => _client.get(Uri.parse(ApiConfig.kategori), headers: headers),
    );

    final data = decoded['data'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(KategoriModel.fromJson)
        .toList();
  }

  Future<KategoriModel> createKategori({
    required String namaKategori,
    String? deskripsi,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final decoded = await _executeJson(
      () => _client.post(
        Uri.parse(ApiConfig.kategori),
        headers: headers,
        body: jsonEncode({
          'nama_kategori': namaKategori.trim(),
          'deskripsi': deskripsi?.trim().isEmpty == true
              ? null
              : deskripsi?.trim(),
        }),
      ),
      clearTokenOn401: true,
    );

    return KategoriModel.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<KategoriModel> updateKategori({
    required int id,
    required String namaKategori,
    String? deskripsi,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final decoded = await _executeJson(
      () => _client.put(
        Uri.parse('${ApiConfig.kategori}/$id'),
        headers: headers,
        body: jsonEncode({
          'nama_kategori': namaKategori.trim(),
          'deskripsi': deskripsi?.trim().isEmpty == true
              ? null
              : deskripsi?.trim(),
        }),
      ),
      clearTokenOn401: true,
    );

    return KategoriModel.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<void> deleteKategori(int id) async {
    final headers = await _buildHeaders(withAuth: true);
    await _executeJson(
      () => _client.delete(
        Uri.parse('${ApiConfig.kategori}/$id'),
        headers: headers,
      ),
      clearTokenOn401: true,
    );
  }

  // ==================== LAPORAN CRUD (RELASI KATEGORI & BUKTI) ====================

  Future<List<LaporanModel>> getLaporans({
    int? idKategori,
    String? query,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final params = <String, String>{};
    if (idKategori != null) params['id_kategori'] = idKategori.toString();
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();

    final uri = Uri.parse(
      ApiConfig.laporan,
    ).replace(queryParameters: params.isEmpty ? null : params);

    final decoded = await _executeJson(
      () => _client.get(uri, headers: headers),
      clearTokenOn401: true,
    );

    final data = decoded['data'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(LaporanModel.fromJson)
        .toList();
  }

  Future<LaporanModel> getLaporanDetail(int kodeLaporan) async {
    final headers = await _buildHeaders(withAuth: true);
    final decoded = await _executeJson(
      () => _client.get(
        Uri.parse('${ApiConfig.laporan}/$kodeLaporan'),
        headers: headers,
      ),
      clearTokenOn401: true,
    );
    return LaporanModel.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<LaporanModel> createLaporan({
    required String judul,
    required String tanggal,
    required String alamat,
    required String deskripsi,
    required int idKategori,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final decoded = await _executeJson(
      () => _client.post(
        Uri.parse(ApiConfig.laporan),
        headers: headers,
        body: jsonEncode({
          'judul': judul.trim(),
          'tanggal': tanggal.trim(),
          'alamat': alamat.trim(),
          'deskripsi': deskripsi.trim(),
          'id_kategori': idKategori,
        }),
      ),
      clearTokenOn401: true,
    );
    return LaporanModel.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<LaporanModel> updateLaporan({
    required int kodeLaporan,
    required String judul,
    required String alamat,
    required String deskripsi,
    String? tanggal,
    int? idKategori,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final body = <String, dynamic>{
      'judul': judul.trim(),
      'alamat': alamat.trim(),
      'deskripsi': deskripsi.trim(),
    };
    if (tanggal != null && tanggal.isNotEmpty) body['tanggal'] = tanggal;
    if (idKategori != null) body['id_kategori'] = idKategori;

    final decoded = await _executeJson(
      () => _client.put(
        Uri.parse('${ApiConfig.laporan}/$kodeLaporan'),
        headers: headers,
        body: jsonEncode(body),
      ),
      clearTokenOn401: true,
    );
    return LaporanModel.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<void> deleteLaporan(int kodeLaporan) async {
    final headers = await _buildHeaders(withAuth: true);
    await _executeJson(
      () => _client.delete(
        Uri.parse('${ApiConfig.laporan}/$kodeLaporan'),
        headers: headers,
      ),
      clearTokenOn401: true,
    );
  }

  // ==================== BUKTI & MULTIPART UPLOAD ====================

  Future<List<BuktiModel>> getBukti({int? kodeLaporan}) async {
    final headers = await _buildHeaders(withAuth: true);
    final uri = Uri.parse(ApiConfig.bukti).replace(
      queryParameters: kodeLaporan == null
          ? null
          : {'kode_laporan': kodeLaporan.toString()},
    );

    final decoded = await _executeJson(
      () => _client.get(uri, headers: headers),
      clearTokenOn401: true,
    );
    final data = decoded['data'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(BuktiModel.fromJson)
        .toList();
  }

  Future<BuktiModel> uploadBukti({
    required int kodeLaporan,
    required UploadFileData file,
    String? deskripsi,
  }) async {
    final validationError = UploadFileData.validate(
      name: file.name,
      sizeBytes: file.sizeBytes,
    );
    if (validationError != null) {
      throw ApiException(statusCode: 422, message: validationError);
    }

    final token = await getToken();
    final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.bukti));
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields['kode_laporan'] = kodeLaporan.toString();
    request.fields['jenis'] = file.jenis;
    if (deskripsi != null && deskripsi.trim().isNotEmpty) {
      request.fields['deskripsi'] = deskripsi.trim();
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        file.bytes,
        filename: file.name,
        contentType: _mediaTypeFor(file.extension),
      ),
    );

    final decoded = await _executeJson(() async {
      final streamed = await _client.send(request).timeout(ApiConfig.timeout);
      return http.Response.fromStream(streamed);
    }, clearTokenOn401: true);

    final data = decoded['data'];
    if (data is Map<String, dynamic>) {
      final merged = Map<String, dynamic>.from(data);
      merged['file_url'] ??= decoded['file_url'];
      return BuktiModel.fromJson(merged);
    }
    throw const ApiException(
      statusCode: 500,
      message: 'Format respons upload bukti tidak valid.',
    );
  }

  Future<void> deleteBukti(int kodeBukti) async {
    final headers = await _buildHeaders(withAuth: true);
    await _executeJson(
      () => _client.delete(
        Uri.parse('${ApiConfig.bukti}/$kodeBukti'),
        headers: headers,
      ),
      clearTokenOn401: true,
    );
  }

  MediaType _mediaTypeFor(String ext) {
    switch (ext.toLowerCase()) {
      case 'png':
        return MediaType('image', 'png');
      case 'mp4':
        return MediaType('video', 'mp4');
      default:
        return MediaType('image', 'jpeg');
    }
  }
}
