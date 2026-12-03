import 'kuliner_model.dart';

/// Model data Penginapan yang dibuat dari App 1 (Web) dan dikelola/diupdate
/// oleh App 2 (Flutter), terintegrasi dengan data Kuliner.
class PenginapanModel {
  final int id;
  final int? peringkat;
  final String namaPenginapan;
  final String kecamatan;
  final String sarapan;
  final double? latitude;
  final double? longitude;
  final double? rating;
  final int? jumlahUlasan;
  final String? foto;
  final String? fotoFasilitas;
  final String? tripadvisorUrl;
  final String tipe;
  final String alamat;
  final int hargaPerMalam;
  final int jumlahKamar;
  final int kamarTersedia;
  final String status;
  final String fasilitas;
  final String deskripsi;
  final int? kulinerId;
  final KulinerModel? kuliner;
  final String? createdBy;
  final String? updatedBy;
  final int version;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? updatedAtRaw;
  final double? jarakKm;

  String? get displayJarak {
    if (jarakKm == null) return null;
    if (jarakKm! < 1.0) {
      return '${(jarakKm! * 1000).round()} m';
    }
    return '${jarakKm!.toStringAsFixed(1)} km';
  }

  const PenginapanModel({
    required this.id,
    this.peringkat,
    required this.namaPenginapan,
    this.kecamatan = 'Medan Kota',
    this.sarapan = 'Tidak',
    this.latitude,
    this.longitude,
    this.rating,
    this.jumlahUlasan,
    this.foto,
    this.fotoFasilitas,
    this.tripadvisorUrl,
    this.tipe = 'Hotel',
    required this.alamat,
    this.hargaPerMalam = 0,
    this.jumlahKamar = 0,
    this.kamarTersedia = 0,
    this.status = 'tersedia',
    this.fasilitas = '',
    this.deskripsi = '',
    this.kulinerId,
    this.kuliner,
    this.createdBy,
    this.updatedBy,
    this.version = 1,
    this.createdAt,
    this.updatedAt,
    this.updatedAtRaw,
    this.jarakKm,
  });

  factory PenginapanModel.fromJson(Map<String, dynamic> json) {
    final kulinerJson = json['kuliner'];
    final parsedKuliner = kulinerJson is Map<String, dynamic>
        ? KulinerModel.fromJson(kulinerJson)
        : null;

    final rawKulinerId = json['kuliner_id'] ?? parsedKuliner?.id;
    final rawKecamatan = (json['kecamatan'] ?? '').toString().trim();
    final rawSarapan = (json['sarapan'] ?? '').toString().trim();
    final sarapanLower = rawSarapan.toLowerCase();
    final normalizedSarapan = switch (sarapanLower) {
      'ya' => 'Ya',
      'all-in' => 'All-in',
      'tidak' => 'Tidak',
      _ => rawSarapan.isNotEmpty ? rawSarapan : 'Tidak',
    };
    final rawFoto = json['foto']?.toString().trim();
    final rawFotoFasilitas = json['foto_fasilitas']?.toString().trim();
    final rawTripadvisor =
        (json['tripadvisor_url'] ?? json['link_tripadvisor'])?.toString().trim();
    final rawUpdatedAt = json['updated_at']?.toString().trim();

    return PenginapanModel(
      id: _toInt(json['id']),
      peringkat: json['peringkat'] == null ? null : _toInt(json['peringkat']),
      namaPenginapan:
          (json['nama_penginapan'] ?? json['nama'] ?? json['name'] ?? '')
              .toString(),
      kecamatan: rawKecamatan.isEmpty ? 'Medan Kota' : rawKecamatan,
      sarapan: normalizedSarapan,
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      rating: _toDouble(json['rating']),
      jumlahUlasan: json['jumlah_ulasan'] == null
          ? null
          : _toInt(json['jumlah_ulasan']),
      foto: (rawFoto == null || rawFoto.isEmpty) ? null : rawFoto,
      fotoFasilitas: (rawFotoFasilitas == null || rawFotoFasilitas.isEmpty)
          ? null
          : rawFotoFasilitas,
      tripadvisorUrl: (rawTripadvisor == null || rawTripadvisor.isEmpty)
          ? null
          : rawTripadvisor,
      tipe: (json['tipe'] ?? json['kategori'] ?? 'Hotel').toString(),
      alamat: (json['alamat'] ?? '').toString(),
      hargaPerMalam: _toInt(json['harga_per_malam'] ?? json['harga'] ?? 0),
      jumlahKamar: _toInt(json['jumlah_kamar'] ?? 0),
      kamarTersedia: _toInt(json['kamar_tersedia'] ?? 0),
      status: (json['status'] ?? 'tersedia').toString(),
      fasilitas: (json['fasilitas'] ?? '').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      kulinerId: rawKulinerId == null ? null : _toInt(rawKulinerId),
      kuliner: parsedKuliner,
      createdBy: json['created_by']?.toString(),
      updatedBy: json['updated_by']?.toString(),
      version: _toInt(json['version'] ?? 1),
      createdAt: _toDateTime(json['created_at']),
      updatedAt: _toDateTime(json['updated_at']),
      updatedAtRaw:
          (rawUpdatedAt == null || rawUpdatedAt.isEmpty) ? null : rawUpdatedAt,
      jarakKm: _toDouble(json['jarak_km'] ?? json['jarak']),
    );
  }

  /// Payload untuk Create (POST) dan Update (PUT) sesuai API CI4 Hotels & `data/schema.sql`.
  Map<String, dynamic> toPayload({bool includeVersion = true}) {
    return {
      if (peringkat != null && peringkat! > 0) 'peringkat': peringkat,
      'nama': namaPenginapan,
      'kecamatan': kecamatan,
      'alamat': alamat,
      'sarapan': sarapan,
      'latitude': latitude,
      'longitude': longitude,
      'foto': foto,
      if (tripadvisorUrl != null) 'link_tripadvisor': tripadvisorUrl,
      if (includeVersion && updatedAt != null)
        'updated_at': updatedAtRaw ?? updatedAt!.toIso8601String(),
    };
  }

  PenginapanModel copyWith({
    int? id,
    int? peringkat,
    String? namaPenginapan,
    String? kecamatan,
    String? sarapan,
    double? latitude,
    double? longitude,
    double? rating,
    int? jumlahUlasan,
    String? foto,
    String? fotoFasilitas,
    String? tripadvisorUrl,
    String? tipe,
    String? alamat,
    int? hargaPerMalam,
    int? jumlahKamar,
    int? kamarTersedia,
    String? status,
    String? fasilitas,
    String? deskripsi,
    int? kulinerId,
    KulinerModel? kuliner,
    String? createdBy,
    String? updatedBy,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? updatedAtRaw,
    double? jarakKm,
  }) {
    return PenginapanModel(
      id: id ?? this.id,
      peringkat: peringkat ?? this.peringkat,
      namaPenginapan: namaPenginapan ?? this.namaPenginapan,
      kecamatan: kecamatan ?? this.kecamatan,
      sarapan: sarapan ?? this.sarapan,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rating: rating ?? this.rating,
      jumlahUlasan: jumlahUlasan ?? this.jumlahUlasan,
      foto: foto ?? this.foto,
      fotoFasilitas: fotoFasilitas ?? this.fotoFasilitas,
      tripadvisorUrl: tripadvisorUrl ?? this.tripadvisorUrl,
      tipe: tipe ?? this.tipe,
      alamat: alamat ?? this.alamat,
      hargaPerMalam: hargaPerMalam ?? this.hargaPerMalam,
      jumlahKamar: jumlahKamar ?? this.jumlahKamar,
      kamarTersedia: kamarTersedia ?? this.kamarTersedia,
      status: status ?? this.status,
      fasilitas: fasilitas ?? this.fasilitas,
      deskripsi: deskripsi ?? this.deskripsi,
      kulinerId: kulinerId ?? this.kulinerId,
      kuliner: kuliner ?? this.kuliner,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedAtRaw: updatedAtRaw ?? this.updatedAtRaw,
      jarakKm: jarakKm ?? this.jarakKm,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    final str = value.toString().trim();
    if (str.isEmpty) return null;
    return double.tryParse(str);
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
