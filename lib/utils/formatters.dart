import '../models/kuliner_model.dart';

/// Helper pemformatan angka Rupiah, jarak, dan tanggal untuk UI SinggahMedan.
String formatRupiah(int amount) {
  final raw = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final reverseIndex = raw.length - i;
    buffer.write(raw[i]);
    if (reverseIndex > 1 && reverseIndex % 3 == 1) {
      buffer.write('.');
    }
  }
  final prefix = amount < 0 ? '-Rp ' : 'Rp ';
  return '$prefix${buffer.toString()}';
}

String formatHargaKuliner(KulinerModel kuliner) {
  if (kuliner.hargaLabel.trim().isNotEmpty) {
    return kuliner.hargaLabel.trim();
  }
  if (kuliner.hargaRataRata > 0) {
    return formatRupiah(kuliner.hargaRataRata);
  }
  return 'Harga bervariasi';
}

String formatJarakKm(double? jarakKm) {
  if (jarakKm == null || jarakKm.isNaN || jarakKm.isInfinite) return '';
  if (jarakKm < 1.0) {
    final meters = (jarakKm * 1000).round();
    return '$meters m';
  }
  return '${jarakKm.toStringAsFixed(1)} km';
}

String formatDateTimeShort(DateTime? dateTime) {
  if (dateTime == null) return '-';
  final local = dateTime.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}

String formatTanggalIndoShort(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '-';
  final dt = DateTime.tryParse(raw.trim());
  if (dt == null) return raw.trim();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}
