import 'kuliner_model.dart';

/// Model data Penginapan yang dibuat dari App 1 (Web) dan dikelola/diupdate
/// oleh App 2 (Flutter), terintegrasi dengan data Kuliner.
class PenginapanModel {
  final int id;
  final String namaPenginapan;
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

  const PenginapanModel({
    required this.id,
    required this.namaPenginapan,
    required this.tipe,
    required this.alamat,
    required this.hargaPerMalam,
    required this.jumlahKamar,
    required this.kamarTersedia,
    required this.status,
    required this.fasilitas,
    required this.deskripsi,
    this.kulinerId,
    this.kuliner,
    this.createdBy,
    this.updatedBy,
    this.version = 1,
    this.createdAt,
    this.updatedAt,
  });

  factory PenginapanModel.fromJson(Map<String, dynamic> json) {
    final kulinerJson = json['kuliner'];
    final parsedKuliner = kulinerJson is Map<String, dynamic>
        ? KulinerModel.fromJson(kulinerJson)
        : null;

    final rawKulinerId = json['kuliner_id'] ?? parsedKuliner?.id;

    return PenginapanModel(
      id: _toInt(json['id']),
      namaPenginapan:
          (json['nama_penginapan'] ?? json['nama'] ?? json['name'] ?? '')
              .toString(),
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
    );
  }

  /// Payload untuk Create (POST) dan Update (PUT).
  /// Menyertakan [version] dan [updated_at] untuk optimistic locking (K7).
  Map<String, dynamic> toPayload({bool includeVersion = true}) {
    return {
      'nama_penginapan': namaPenginapan,
      'tipe': tipe,
      'alamat': alamat,
      'harga_per_malam': hargaPerMalam,
      'jumlah_kamar': jumlahKamar,
      'kamar_tersedia': kamarTersedia,
      'status': status,
      'fasilitas': fasilitas,
      'deskripsi': deskripsi,
      'kuliner_id': kulinerId,
      if (includeVersion) 'version': version,
      if (includeVersion && updatedAt != null)
        'updated_at': updatedAt!.toIso8601String(),
    };
  }

  PenginapanModel copyWith({
    int? id,
    String? namaPenginapan,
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
  }) {
    return PenginapanModel(
      id: id ?? this.id,
      namaPenginapan: namaPenginapan ?? this.namaPenginapan,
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
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
