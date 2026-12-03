import 'penginapan_model.dart';

/// Model data Kuliner dari API kuliner yang terintegrasi dengan Penginapan.
class KulinerModel {
  final int id;
  final String sumberId;
  final String namaKuliner;
  final String kategori;
  final String kecamatan;
  final double? rating;
  final String alamat;
  final String hargaLabel;
  final int hargaRataRata;
  final String jamBuka;
  final String? foto;
  final String? url;
  final double? latitude;
  final double? longitude;
  final double? jarakKm;
  final String? syncedAt;

  const KulinerModel({
    required this.id,
    this.sumberId = '',
    required this.namaKuliner,
    required this.kategori,
    required this.kecamatan,
    this.rating,
    required this.alamat,
    this.hargaLabel = '',
    required this.hargaRataRata,
    required this.jamBuka,
    this.foto,
    this.url,
    this.latitude,
    this.longitude,
    this.jarakKm,
    this.syncedAt,
  });

  String get lookupId =>
      sumberId.trim().isNotEmpty ? sumberId.trim() : id.toString();

  String get apiIdentifier => lookupId;

  String get displayHarga {
    if (hargaLabel.trim().isNotEmpty) return hargaLabel.trim();
    if (hargaRataRata > 0) return 'Rp ${_fmtNum(hargaRataRata)}';
    return '-';
  }

  String? get displayJarak {
    if (jarakKm == null) return null;
    if (jarakKm! < 1.0) {
      return '${(jarakKm! * 1000).round()} m';
    }
    return '${jarakKm!.toStringAsFixed(1)} km';
  }

  factory KulinerModel.fromJson(Map<String, dynamic> json) {
    final rawHarga = json['harga'];
    String hargaStr = '';
    int hargaInt = 0;

    if (rawHarga is Map<String, dynamic>) {
      final minVal = _toInt(rawHarga['min']);
      final maxVal = _toInt(rawHarga['max']);
      if (minVal > 0 && maxVal > 0) {
        hargaStr = 'Rp ${_fmtNum(minVal)} - Rp ${_fmtNum(maxVal)}';
        hargaInt = ((minVal + maxVal) / 2).round();
      } else if (minVal > 0) {
        hargaStr = 'Rp ${_fmtNum(minVal)}';
        hargaInt = minVal;
      }
    } else if (rawHarga != null) {
      final s = rawHarga.toString().trim();
      final parsedInt = int.tryParse(s);
      if (parsedInt != null) {
        hargaInt = parsedInt;
      } else if (s.isNotEmpty && s != '-' && s != '0') {
        hargaStr = s;
      }
    }

    if (hargaInt == 0) {
      hargaInt = _toInt(json['harga_rata_rata'] ?? 0);
    }

    double? lat = _toDoubleOrNull(json['latitude']);
    double? lng = _toDoubleOrNull(json['longitude']);
    if ((lat == null || lng == null) && json['lokasi'] is Map<String, dynamic>) {
      final lok = json['lokasi'] as Map<String, dynamic>;
      lat ??= _toDoubleOrNull(lok['lat'] ?? lok['latitude']);
      lng ??= _toDoubleOrNull(lok['lng'] ?? lok['longitude']);
    }

    final rawId = json['local_id'] ?? json['id'];
    final rawSumber = (json['sumber_id'] ?? json['id'] ?? '').toString().trim();
    final rawFoto = json['foto']?.toString().trim();
    final rawUrl = json['url']?.toString().trim();
    final rawSynced = json['synced_at']?.toString().trim();

    return KulinerModel(
      id: _toInt(rawId),
      sumberId: rawSumber,
      namaKuliner: (json['nama_kuliner'] ?? json['nama'] ?? json['name'] ?? '')
          .toString(),
      kategori: (json['kategori'] ?? json['jenis'] ?? 'Umum').toString(),
      kecamatan: (json['kecamatan'] ?? '-').toString(),
      rating: _toDoubleOrNull(json['rating']),
      alamat: (json['alamat'] ??
              (json['lokasi'] is String ? json['lokasi'] : null) ??
              '-')
          .toString(),
      hargaLabel: hargaStr,
      hargaRataRata: hargaInt,
      jamBuka: (json['jam_buka'] ?? '08:00 - 22:00').toString(),
      foto: (rawFoto == null || rawFoto.isEmpty) ? null : rawFoto,
      url: (rawUrl == null || rawUrl.isEmpty) ? null : rawUrl,
      latitude: lat,
      longitude: lng,
      jarakKm: _toDoubleOrNull(json['jarak_km'] ?? json['jarak']),
      syncedAt: (rawSynced == null || rawSynced.isEmpty) ? null : rawSynced,
    );
  }

  KulinerModel copyWith({
    double? jarakKm,
  }) {
    return KulinerModel(
      id: id,
      sumberId: sumberId,
      namaKuliner: namaKuliner,
      kategori: kategori,
      kecamatan: kecamatan,
      rating: rating,
      alamat: alamat,
      hargaLabel: hargaLabel,
      hargaRataRata: hargaRataRata,
      jamBuka: jamBuka,
      foto: foto,
      url: url,
      latitude: latitude,
      longitude: longitude,
      jarakKm: jarakKm ?? this.jarakKm,
      syncedAt: syncedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sumber_id': sumberId,
      'nama_kuliner': namaKuliner,
      'kategori': kategori,
      'kecamatan': kecamatan,
      'rating': rating,
      'alamat': alamat,
      'harga': hargaLabel.isNotEmpty ? hargaLabel : hargaRataRata,
      'harga_rata_rata': hargaRataRata,
      'jam_buka': jamBuka,
      'foto': foto,
      'url': url,
      'latitude': latitude,
      'longitude': longitude,
      'jarak_km': jarakKm,
      'synced_at': syncedAt,
    };
  }

  static String _fmtNum(int amount) {
    final raw = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final reverseIndex = raw.length - i;
      buffer.write(raw[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _toDoubleOrNull(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

/// Detail lengkap Kuliner (setara dengan halaman detail kuliner di web Singgah Medan).
class KulinerDetailModel {
  final KulinerModel kuliner;
  final String deskripsi;
  final String telepon;
  final String infoHalal;
  final String jenisMasakan;
  final String googleMapsUrl;
  final List<Map<String, dynamic>> menus;
  final List<Map<String, dynamic>> ulasan;
  final String ulasanError;
  final List<PenginapanModel> hotelsTerdekat;

  const KulinerDetailModel({
    required this.kuliner,
    this.deskripsi = '',
    this.telepon = '',
    this.infoHalal = '',
    this.jenisMasakan = '',
    this.googleMapsUrl = '',
    this.menus = const [],
    this.ulasan = const [],
    this.ulasanError = '',
    this.hotelsTerdekat = const [],
  });

  factory KulinerDetailModel.fromJson(Map<String, dynamic> json) {
    final kuliner = KulinerModel.fromJson(json);
    final rawMenus = json['menus'] ?? json['menu'];
    final menus = rawMenus is List
        ? rawMenus.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    final rawUlasan = json['ulasan'];
    final ulasan = rawUlasan is List
        ? rawUlasan.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    final rawHotels = json['hotels_terdekat'] ?? json['hotels'];
    final hotels = rawHotels is List
        ? rawHotels
            .whereType<Map<String, dynamic>>()
            .map(PenginapanModel.fromJson)
            .toList()
        : <PenginapanModel>[];

    return KulinerDetailModel(
      kuliner: kuliner,
      deskripsi: (json['deskripsi'] ?? '').toString().trim(),
      telepon: (json['telepon'] ?? json['no_hp'] ?? '').toString().trim(),
      infoHalal: (json['info_halal'] ?? '').toString().trim(),
      jenisMasakan: (json['jenis_masakan'] ?? '').toString().trim(),
      googleMapsUrl:
          (json['google_maps_url'] ?? json['link_maps'] ?? '').toString().trim(),
      menus: menus,
      ulasan: ulasan,
      ulasanError: (json['ulasan_error'] ?? '').toString().trim(),
      hotelsTerdekat: hotels,
    );
  }
}
