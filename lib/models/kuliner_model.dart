/// Model data Kuliner dari API kuliner yang terintegrasi dengan Penginapan.
class KulinerModel {
  final int id;
  final String namaKuliner;
  final String kategori;
  final String kecamatan;
  final double? rating;
  final String alamat;
  final int hargaRataRata;
  final String jamBuka;

  const KulinerModel({
    required this.id,
    required this.namaKuliner,
    required this.kategori,
    required this.kecamatan,
    this.rating,
    required this.alamat,
    required this.hargaRataRata,
    required this.jamBuka,
  });

  factory KulinerModel.fromJson(Map<String, dynamic> json) {
    return KulinerModel(
      id: _toInt(json['id']),
      namaKuliner: (json['nama_kuliner'] ?? json['nama'] ?? json['name'] ?? '')
          .toString(),
      kategori: (json['kategori'] ?? json['jenis'] ?? 'Umum').toString(),
      kecamatan: (json['kecamatan'] ?? '-').toString(),
      rating: _toDoubleOrNull(json['rating']),
      alamat: (json['alamat'] ?? json['lokasi'] ?? '-').toString(),
      hargaRataRata: _toInt(json['harga_rata_rata'] ?? json['harga'] ?? 0),
      jamBuka: (json['jam_buka'] ?? '08:00 - 22:00').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_kuliner': namaKuliner,
      'kategori': kategori,
      'kecamatan': kecamatan,
      'rating': rating,
      'alamat': alamat,
      'harga_rata_rata': hargaRataRata,
      'jam_buka': jamBuka,
    };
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
