/// Helper pemformatan angka Rupiah dan tanggal untuk UI SinggahMedan.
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

String formatDateTimeShort(DateTime? dateTime) {
  if (dateTime == null) return '-';
  final local = dateTime.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}
