import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/api_exception.dart';
import '../models/kuliner_model.dart';
import '../models/penginapan_model.dart';
import '../models/user_model.dart';
import 'auth_session.dart';

/// Client HTTP terpusat untuk berkomunikasi dengan Web API yang sama
/// dengan App 1 (Web) — menangani Auth Token, CRUD Penginapan, API Kuliner,
/// validasi 422, otorisasi 401/403, dan konflik konkurensi 409.
class ApiService {
  final AuthSession session;
  final http.Client _client;

  ApiService({required this.session, http.Client? client})
    : _client = client ?? http.Client();

  Map<String, String> _headers({bool withAuth = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
    if (withAuth && session.token != null && session.token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${session.token}';
    }
    return headers;
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final raw = '${session.baseUrl}$path';
    final uri = Uri.parse(raw);
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  /// Login memakai endpoint autentikasi yang sama dengan App 1 (Web).
  Future<void> login({required String email, required String password}) async {
    final response = await _send(
      () => _client.post(
        _buildUri(ApiConfig.loginEndpoint),
        headers: _headers(withAuth: false),
        body: jsonEncode({'email': email.trim(), 'password': password}),
      ),
    );

    final body = _decodeBody(response);
    final payload = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;

    final token = (payload['token'] ?? payload['access_token'] ?? '')
        .toString();
    if (token.isEmpty) {
      throw const ApiException(
        statusCode: 500,
        message: 'Token autentikasi tidak ditemukan pada response server.',
      );
    }

    final userMap = payload['user'] is Map<String, dynamic>
        ? payload['user'] as Map<String, dynamic>
        : <String, dynamic>{
            'id': payload['id'] ?? 0,
            'name': payload['name'] ?? email.split('@').first,
            'email': email.trim(),
            'role': payload['role'] ?? 'operator',
          };

    await session.saveSession(token: token, user: UserModel.fromJson(userMap));
  }

  /// Mendaftarkan akun pengguna baru.
  Future<void> register({
    required String nama,
    required String email,
    required String noHp,
    String? jenisKelamin,
    String? tanggalLahir,
    String? kotaAsal,
    required String password,
    required String passwordConfirmation,
  }) async {
    final payload = <String, dynamic>{
      'nama': nama.trim(),
      'email': email.trim(),
      'no_hp': noHp.trim(),
      'password': password,
      'password2': passwordConfirmation,
      'password_confirmation': passwordConfirmation,
      if (jenisKelamin != null && jenisKelamin.trim().isNotEmpty)
        'jenis_kelamin': jenisKelamin.trim(),
      if (tanggalLahir != null && tanggalLahir.trim().isNotEmpty)
        'tanggal_lahir': tanggalLahir.trim(),
      if (kotaAsal != null && kotaAsal.trim().isNotEmpty)
        'kota_asal': kotaAsal.trim(),
    };

    final response = await _send(
      () => _client.post(
        _buildUri(ApiConfig.registerEndpoint),
        headers: _headers(withAuth: false),
        body: jsonEncode(payload),
      ),
    );

    final body = _decodeBody(response);
    final data = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;

    final token = (data['token'] ?? data['access_token'] ?? '').toString();
    if (token.isNotEmpty) {
      final userMap = data['user'] is Map<String, dynamic>
          ? data['user'] as Map<String, dynamic>
          : <String, dynamic>{
              'id': data['id'] ?? 0,
              'name': data['name'] ?? data['nama'] ?? nama.trim(),
              'email': email.trim(),
              'role': data['role'] ?? 'user',
            };

      await session.saveSession(
        token: token,
        user: UserModel.fromJson(userMap),
      );
    }
  }

  Future<void> logout() async {
    try {
      await _send(
        () => _client.post(
          _buildUri(ApiConfig.logoutEndpoint),
          headers: _headers(),
        ),
      );
    } catch (_) {
      // Tetap bersihkan sesi lokal meskipun token sudah kedaluwarsa di server.
    } finally {
      await session.clearSession();
    }
  }

  /// Mengambil daftar penginapan (termasuk data yang dibuat dari App 1).
  Future<List<PenginapanModel>> fetchPenginapan({
    String? search,
    String? status,
    String? kecamatan,
    String? sarapan,
    double? ratingMin,
    String? sort,
    int limit = 50,
  }) async {
    final query = <String, String>{'limit': limit.toString()};
    if (search != null && search.trim().isNotEmpty) {
      query['q'] = search.trim();
    }
    if (status != null && status.isNotEmpty && status != 'semua') {
      query['status'] = status;
    }
    if (kecamatan != null && kecamatan.trim().isNotEmpty) {
      query['kecamatan'] = kecamatan.trim();
    }
    if (sarapan != null && sarapan.trim().isNotEmpty) {
      query['sarapan'] = sarapan.trim();
    }
    if (ratingMin != null && ratingMin > 0) {
      query['rating_min'] = ratingMin.toString();
    }
    if (sort != null && sort.trim().isNotEmpty) {
      query['sort'] = sort.trim();
    }

    final response = await _send(
      () => _client.get(
        _buildUri(ApiConfig.penginapanEndpoint, query),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    final items = _extractList(body['data'] ?? body['items'] ?? body);
    return items
        .whereType<Map<String, dynamic>>()
        .map(PenginapanModel.fromJson)
        .toList();
  }

  /// Mengambil detail terbaru penginapan dari server (memastikan version terbaru).
  Future<PenginapanModel> fetchPenginapanDetail(int id) async {
    final response = await _send(
      () => _client.get(
        _buildUri('${ApiConfig.penginapanEndpoint}/$id'),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    final data = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    return PenginapanModel.fromJson(data);
  }

  /// Menambahkan data penginapan baru dari App 2 (Flutter).
  Future<PenginapanModel> createPenginapan(PenginapanModel item) async {
    final response = await _send(
      () => _client.post(
        _buildUri(ApiConfig.penginapanEndpoint),
        headers: _headers(),
        body: jsonEncode(item.toPayload(includeVersion: false)),
      ),
    );

    final body = _decodeBody(response);
    final data = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    return PenginapanModel.fromJson(data);
  }

  /// Fokus utama App 2: Mengupdate data penginapan yang dibuat dari App 1 (Web).
  /// Mengirimkan [version] & [updated_at] agar konflik update (409) terdeteksi.
  Future<PenginapanModel> updatePenginapan(PenginapanModel item) async {
    final response = await _send(
      () => _client.put(
        _buildUri('${ApiConfig.penginapanEndpoint}/${item.id}'),
        headers: _headers(),
        body: jsonEncode(item.toPayload(includeVersion: true)),
      ),
    );

    final body = _decodeBody(response);
    final data = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    return PenginapanModel.fromJson(data);
  }

  /// Menghapus penginapan (menangani restrict/cascade dari relasi database).
  Future<String> deletePenginapan(int id) async {
    final response = await _send(
      () => _client.delete(
        _buildUri('${ApiConfig.penginapanEndpoint}/$id'),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Data penginapan berhasil dihapus.').toString();
  }

  /// Mengambil daftar kuliner dari API kuliner yang terintegrasi.
  Future<List<KulinerModel>> fetchKuliner({int limit = 100}) async {
    final response = await _send(
      () => _client.get(
        _buildUri(ApiConfig.kulinerEndpoint, {'limit': limit.toString()}),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    final items = _extractList(body['data'] ?? body['items'] ?? body);
    return items
        .whereType<Map<String, dynamic>>()
        .map(KulinerModel.fromJson)
        .toList();
  }

  /// Mengambil detail lengkap restoran kuliner (menu, ulasan, penginapan terdekat).
  Future<KulinerDetailModel> fetchKulinerDetail(String idOrSumber) async {
    final response = await _send(
      () => _client.get(
        _buildUri('${ApiConfig.kulinerEndpoint}/$idOrSumber'),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    final data = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    return KulinerDetailModel.fromJson(data);
  }

  /// Mengambil rekomendasi kuliner terdekat dari sebuah hotel via API Kuliner.
  Future<List<KulinerModel>> fetchHotelNearbyKuliner(
    PenginapanModel hotel, {
    int limit = 6,
  }) async {
    try {
      final response = await _send(
        () => _client.get(
          _buildUri('${ApiConfig.penginapanEndpoint}/${hotel.id}/kuliner'),
          headers: _headers(),
        ),
      );
      final body = _decodeBody(response);
      final items = _extractList(body['data'] ?? body['items'] ?? body);
      final list = items
          .whereType<Map<String, dynamic>>()
          .map(KulinerModel.fromJson)
          .toList();
      if (list.isNotEmpty) return list;
    } catch (_) {
      // Fallback ke perhitungan jarak Haversine lokal dari daftar kuliner.
    }

    try {
      final all = await fetchKuliner(limit: 100);
      if (all.isEmpty) return const [];

      if (hotel.latitude != null && hotel.longitude != null) {
        final withDist = <KulinerModel>[];
        for (final k in all) {
          if (k.latitude != null && k.longitude != null) {
            final d = _haversineKm(
              hotel.latitude!,
              hotel.longitude!,
              k.latitude!,
              k.longitude!,
            );
            withDist.add(k.copyWith(jarakKm: d));
          }
        }
        withDist.sort(
          (a, b) => (a.jarakKm ?? 999).compareTo(b.jarakKm ?? 999),
        );
        if (withDist.isNotEmpty) {
          return withDist.take(limit).toList();
        }
      }

      final sameKec = all
          .where(
            (k) =>
                k.kecamatan.toLowerCase().trim() ==
                hotel.kecamatan.toLowerCase().trim(),
          )
          .toList();
      if (sameKec.isNotEmpty) return sameKec.take(limit).toList();
      return all.take(limit).toList();
    } catch (_) {
      return const [];
    }
  }

  static double _haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _deg2rad(lat2 - lat1);
    final dLng = _deg2rad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg2rad(lat1)) *
            math.cos(_deg2rad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _deg2rad(double deg) => deg * (math.pi / 180.0);

  /// Mengambil data ringkasan dan daftar untuk dashboard user (/akun).
  Future<Map<String, dynamic>> fetchUserDashboard() async {
    final response = await _send(
      () => _client.get(
        _buildUri(ApiConfig.userDashboardEndpoint),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    return body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
  }

  /// Memperbarui profil user dan opsional mengganti password.
  Future<String> updateUserProfile({
    required String nama,
    required String email,
    String? noHp,
    String? jenisKelamin,
    String? tanggalLahir,
    String? kotaAsal,
    String? passwordLama,
    String? passwordBaru,
    String? passwordKonfirmasi,
  }) async {
    final payload = <String, dynamic>{
      'nama': nama.trim(),
      'email': email.trim(),
      'no_hp': (noHp ?? '').trim(),
      'jenis_kelamin': (jenisKelamin ?? '').trim(),
      'tanggal_lahir': (tanggalLahir ?? '').trim(),
      'kota_asal': (kotaAsal ?? '').trim(),
      if (passwordBaru != null && passwordBaru.isNotEmpty) ...{
        'password_lama': passwordLama ?? '',
        'password_baru': passwordBaru,
        'password_konfirmasi': passwordKonfirmasi ?? '',
      },
    };

    final response = await _send(
      () => _client.put(
        _buildUri(ApiConfig.userProfileEndpoint),
        headers: _headers(),
        body: jsonEncode(payload),
      ),
    );

    final body = _decodeBody(response);
    if (body['data'] is Map<String, dynamic> && session.token != null) {
      final updatedUser = UserModel.fromJson(
        body['data'] as Map<String, dynamic>,
      );
      await session.saveSession(token: session.token!, user: updatedUser);
    }
    return (body['message'] ?? 'Profil berhasil diperbarui.').toString();
  }

  /// Toggle simpan/hapus hotel favorit user.
  Future<({bool favorited, String message})> toggleFavorit(int hotelId) async {
    final response = await _send(
      () => _client.post(
        _buildUri('${ApiConfig.favoritEndpoint}/$hotelId'),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    return (
      favorited: body['favorited'] == true,
      message: (body['message'] ?? 'Favorit diperbarui.').toString(),
    );
  }

  /// Mengirim ulasan baru untuk sebuah hotel.
  Future<String> submitReview({
    required int hotelId,
    required int rating,
    String? judul,
    required String isi,
  }) async {
    final response = await _send(
      () => _client.post(
        _buildUri(ApiConfig.reviewsEndpoint),
        headers: _headers(),
        body: jsonEncode({
          'hotel_id': hotelId,
          'rating': rating,
          if (judul != null && judul.trim().isNotEmpty) 'judul': judul.trim(),
          'isi': isi.trim(),
        }),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Ulasan berhasil disimpan.').toString();
  }

  /// Mengirim pertanyaan baru (QnA) untuk sebuah hotel.
  Future<String> submitPertanyaan({
    required int hotelId,
    required String pertanyaan,
  }) async {
    final response = await _send(
      () => _client.post(
        _buildUri('${ApiConfig.penginapanEndpoint}/$hotelId/tanya'),
        headers: _headers(),
        body: jsonEncode({'pertanyaan': pertanyaan.trim()}),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Pertanyaan berhasil diajukan.').toString();
  }

  /// Memperbarui pertanyaan QnA milik sendiri.
  Future<String> updatePertanyaan({
    required int id,
    required String pertanyaan,
  }) async {
    final response = await _send(
      () => _client.put(
        _buildUri('${ApiConfig.tanyaEndpoint}/$id'),
        headers: _headers(),
        body: jsonEncode({'pertanyaan': pertanyaan.trim()}),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Pertanyaan berhasil diperbarui.').toString();
  }

  /// Menghapus pertanyaan QnA milik sendiri.
  Future<String> deletePertanyaan(int id) async {
    final response = await _send(
      () => _client.delete(
        _buildUri('${ApiConfig.tanyaEndpoint}/$id'),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Pertanyaan berhasil dihapus.').toString();
  }

  /// Mengambil daftar kecamatan penginapan di Medan.
  Future<List<String>> fetchKecamatan() async {
    final response = await _send(
      () => _client.get(
        _buildUri(ApiConfig.kecamatanEndpoint),
        headers: _headers(),
      ),
    );
    final body = _decodeBody(response);
    final list = _extractList(body['data'] ?? body);
    return list
        .map((e) => e is Map ? (e['kecamatan'] ?? '').toString() : e.toString())
        .where((e) => e.trim().isNotEmpty)
        .toList();
  }

  /// Mengambil daftar ulasan publik untuk hotel tertentu.
  Future<List<Map<String, dynamic>>> fetchHotelReviews(int hotelId) async {
    final response = await _send(
      () => _client.get(
        _buildUri(ApiConfig.reviewsEndpoint, {'hotel_id': hotelId.toString()}),
        headers: _headers(),
      ),
    );
    final body = _decodeBody(response);
    return _extractList(body['data'] ?? body)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  /// Memperbarui ulasan milik sendiri.
  Future<String> updateReview({
    required int id,
    required int rating,
    String? judul,
    required String isi,
  }) async {
    final response = await _send(
      () => _client.put(
        _buildUri('${ApiConfig.reviewsEndpoint}/$id'),
        headers: _headers(),
        body: jsonEncode({
          'rating': rating,
          'judul': (judul ?? '').trim(),
          'isi': isi.trim(),
        }),
      ),
    );
    final body = _decodeBody(response);
    return (body['message'] ?? 'Ulasan berhasil diperbarui.').toString();
  }

  /// Menghapus ulasan milik sendiri.
  Future<String> deleteReview(int id) async {
    final response = await _send(
      () => _client.delete(
        _buildUri('${ApiConfig.reviewsEndpoint}/$id'),
        headers: _headers(),
      ),
    );
    final body = _decodeBody(response);
    return (body['message'] ?? 'Ulasan berhasil dihapus.').toString();
  }

  /// Mengambil daftar QnA publik pada hotel tertentu.
  Future<List<Map<String, dynamic>>> fetchHotelPertanyaan(int hotelId) async {
    final response = await _send(
      () => _client.get(
        _buildUri('${ApiConfig.penginapanEndpoint}/$hotelId/tanya'),
        headers: _headers(),
      ),
    );
    final body = _decodeBody(response);
    return _extractList(body['data'] ?? body)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  /// Mengirim jawaban pada pertanyaan QnA hotel.
  Future<String> jawabPertanyaan({
    required int id,
    required String jawaban,
  }) async {
    final response = await _send(
      () => _client.post(
        _buildUri('${ApiConfig.tanyaEndpoint}/$id/jawab'),
        headers: _headers(),
        body: jsonEncode({'jawaban': jawaban.trim()}),
      ),
    );
    final body = _decodeBody(response);
    return (body['message'] ?? 'Jawaban berhasil dikirim.').toString();
  }

  /// Mengambil notifikasi balasan QnA user.
  Future<Map<String, dynamic>> fetchNotifikasi() async {
    final response = await _send(
      () => _client.get(
        _buildUri(ApiConfig.notifikasiEndpoint),
        headers: _headers(),
      ),
    );
    final body = _decodeBody(response);
    return body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
  }

  /// Menandai semua notifikasi user sudah dibaca.
  Future<void> bacaNotifikasi() async {
    await _send(
      () => _client.post(
        _buildUri('${ApiConfig.notifikasiEndpoint}/baca'),
        headers: _headers(),
      ),
    );
  }

  /// Reset password akun user dengan email + tanggal lahir.
  Future<String> lupaSandi({
    required String email,
    required String tanggalLahir,
    required String password,
    required String password2,
  }) async {
    final response = await _send(
      () => _client.post(
        _buildUri(ApiConfig.lupaSandiEndpoint),
        headers: _headers(withAuth: false),
        body: jsonEncode({
          'email': email.trim(),
          'tanggal_lahir': tanggalLahir.trim(),
          'password': password,
          'password2': password2,
        }),
      ),
    );
    final body = _decodeBody(response);
    return (body['message'] ?? 'Password berhasil diperbarui.').toString();
  }

  /// Mengambil data ringkasan dan daftar untuk dashboard admin.
  Future<Map<String, dynamic>> fetchAdminDashboard() async {
    final response = await _send(
      () => _client.get(_buildUri('/admin/dashboard'), headers: _headers()),
    );

    final body = _decodeBody(response);
    return body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
  }

  /// Memperbarui status dan balasan admin pada pesan masuk.
  Future<String> updateAdminPesan({
    required int id,
    required String status,
    required String balasanAdmin,
  }) async {
    final response = await _send(
      () => _client.post(
        _buildUri('/admin/pesan/$id/status'),
        headers: _headers(),
        body: jsonEncode({
          'status': status,
          'balasan_admin': balasanAdmin.trim(),
        }),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Status pesan berhasil diperbarui.').toString();
  }

  /// Menghapus ulasan berdasarkan ID.
  Future<String> deleteAdminUlasan(int id) async {
    final response = await _send(
      () => _client.delete(_buildUri('/admin/ulasan/$id'), headers: _headers()),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Ulasan berhasil dihapus.').toString();
  }

  /// Menghapus pesan / QnA berdasarkan ID.
  Future<String> deleteAdminPesan(int id) async {
    final response = await _send(
      () => _client.delete(_buildUri('/admin/pesan/$id'), headers: _headers()),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Pertanyaan QnA berhasil dihapus.').toString();
  }

  /// Mengubah peran pengguna (admin/user) berdasarkan ID.
  Future<String> toggleAdminPenggunaPeran(int id) async {
    final response = await _send(
      () => _client.patch(
        _buildUri('/admin/pengguna/$id/peran'),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Peran pengguna berhasil diperbarui.')
        .toString();
  }

  /// Menghapus pengguna berdasarkan ID.
  Future<String> deleteAdminPengguna(int id) async {
    final response = await _send(
      () =>
          _client.delete(_buildUri('/admin/pengguna/$id'), headers: _headers()),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Pengguna berhasil dihapus.').toString();
  }

  /// Melakukan sinkronisasi data kuliner dari API eksternal.
  Future<String> sinkronAdminKuliner() async {
    final response = await _send(
      () => _client.post(
        _buildUri('/admin/kuliner/sinkron'),
        headers: _headers(),
      ),
    );

    final body = _decodeBody(response);
    return (body['message'] ?? 'Sinkronisasi data kuliner berhasil.')
        .toString();
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(ApiConfig.requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }
      if (response.statusCode >= 400 && response.body.contains('ERR_NGROK')) {
        throw const ApiException(
          statusCode: 503,
          message: 'Server sedang tidak dapat dijangkau. Silakan coba beberapa saat lagi.',
        );
      }
      throw _parseError(response);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await session.clearSession();
      }
      rethrow;
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Koneksi ke server timeout. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Gagal mengirim permintaan ke server. Pastikan koneksi internet aktif.',
      );
    }
  }

  Map<String, dynamic> _decodeBody(http.Response response) {
    if (response.body.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'data': decoded};
    } catch (_) {
      return const {};
    }
  }

  List<dynamic> _extractList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is List) return raw['data'] as List;
      if (raw['items'] is List) return raw['items'] as List;
    }
    return const [];
  }

  ApiException _parseError(http.Response response) {
    final body = _decodeBody(response);
    final statusCode = response.statusCode;

    final rawErrors = body['errors'];
    final fieldErrors = <String, List<String>>{};
    if (rawErrors is Map<String, dynamic>) {
      for (final entry in rawErrors.entries) {
        if (entry.value is List) {
          fieldErrors[entry.key] = (entry.value as List)
              .map((e) => e.toString())
              .toList();
        } else if (entry.value != null) {
          fieldErrors[entry.key] = [entry.value.toString()];
        }
      }
    }

    String message = (body['message'] ?? '').toString().trim();
    if (message.isEmpty) {
      message = switch (statusCode) {
        401 =>
          'Sesi berakhir atau token tidak valid (401). Silakan login ulang.',
        403 => 'Akses ditolak (403). Role akun Anda tidak memiliki hak untuk aksi ini.',
        404 => 'Data tidak ditemukan di server (404).',
        409 => 'Konflik data (409): Data telah diubah oleh App 1/pengguna lain. Muat ulang data terbaru.',
        422 => 'Validasi input gagal (422). Periksa kembali isian formulir.',
        _ => 'Terjadi kesalahan pada server (HTTP $statusCode).',
      };
    }

    return ApiException(
      statusCode: statusCode,
      message: message,
      fieldErrors: fieldErrors,
    );
  }
}
