import 'package:material_ui/material_ui.dart';

import '../models/api_exception.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'penginapan_form_screen.dart';

/// Halaman detail Penginapan beserta informasi Kuliner terintegrasi.
class PenginapanDetailScreen extends StatefulWidget {
  final ApiService apiService;
  final PenginapanModel penginapan;
  final bool isAdmin;

  const PenginapanDetailScreen({
    super.key,
    required this.apiService,
    required this.penginapan,
    this.isAdmin = false,
  });

  @override
  State<PenginapanDetailScreen> createState() => _PenginapanDetailScreenState();
}

class _PenginapanDetailScreenState extends State<PenginapanDetailScreen> {
  late PenginapanModel _data;
  bool _hasChanged = false;
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _qnaList = [];
  bool _loadingSocial = true;

  @override
  void initState() {
    super.initState();
    _data = widget.penginapan;
    _loadSocialData();
  }

  Future<void> _loadSocialData() async {
    setState(() => _loadingSocial = true);
    try {
      final results = await Future.wait([
        widget.apiService.fetchHotelReviews(_data.id),
        widget.apiService.fetchHotelPertanyaan(_data.id),
      ]);
      if (!mounted) return;
      setState(() {
        _reviews = results[0];
        _qnaList = results[1];
      });
    } catch (_) {
      // Abaikan error parsial agar detail hotel tetap tampil.
    } finally {
      if (mounted) setState(() => _loadingSocial = false);
    }
  }

  String? _resolveFotoUrl(String? raw) {
    final f = (raw ?? '').trim();
    if (f.isEmpty) return null;
    if (f.startsWith('http://') || f.startsWith('https://')) return f;
    final base = widget.apiService.session.baseUrl.replaceFirst(
      RegExp(r'/api(/v1)?$'),
      '',
    );
    final path = f.startsWith('/') ? f : '/$f';
    return '$base$path';
  }

  Future<void> _jawabPertanyaan(int inquiryId) async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jawab Pertanyaan'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Jawaban Anda',
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Jawaban minimal 3 karakter.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Kirim Jawaban'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        final msg = await widget.apiService.jawabPertanyaan(
          id: inquiryId,
          jawaban: ctrl.text,
        );
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(msg)));
        }
        await _loadSocialData();
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message), backgroundColor: Colors.red),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal mengirim jawaban.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
    ctrl.dispose();
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PenginapanFormScreen(
          apiService: widget.apiService,
          initialData: _data,
        ),
      ),
    );
    if (updated == true) {
      _hasChanged = true;
      try {
        final fresh = await widget.apiService.fetchPenginapanDetail(_data.id);
        if (mounted) {
          setState(() => _data = fresh);
        }
      } catch (_) {
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kuliner = _data.kuliner;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanged);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Penginapan'),
          actions: [
            if (widget.isAdmin)
              IconButton(
                tooltip: 'Update Data',
                onPressed: _openEdit,
                icon: const Icon(Icons.edit),
              ),
          ],
        ),
        bottomNavigationBar: widget.isAdmin
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: _openEdit,
                    icon: const Icon(Icons.edit_note),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Update Data Penginapan'),
                    ),
                  ),
                ),
              )
            : null,
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_resolveFotoUrl(_data.foto) != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  _resolveFotoUrl(_data.foto)!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 140,
                    color: theme.colorScheme.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: const Icon(Icons.hotel_outlined, size: 48),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              _data.namaPenginapan,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${_data.tipe} • Status: ${_data.status.toUpperCase()}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            _DetailTile(
              icon: Icons.location_on_outlined,
              title: 'Alamat',
              value: _data.alamat,
            ),
            _DetailTile(
              icon: Icons.payments_outlined,
              title: 'Harga per Malam',
              value: formatRupiah(_data.hargaPerMalam),
            ),
            _DetailTile(
              icon: Icons.bed_outlined,
              title: 'Ketersediaan Kamar',
              value:
                  '${_data.kamarTersedia} tersedia dari ${_data.jumlahKamar} kamar',
            ),
            _DetailTile(
              icon: Icons.room_service_outlined,
              title: 'Fasilitas',
              value: _data.fasilitas.isEmpty ? '-' : _data.fasilitas,
            ),
            _DetailTile(
              icon: Icons.description_outlined,
              title: 'Deskripsi',
              value: _data.deskripsi.isEmpty ? '-' : _data.deskripsi,
            ),
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.secondaryContainer.withValues(
                alpha: 0.45,
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.restaurant,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Integrasi API Kuliner',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (kuliner == null)
                      const Text('Belum ada kuliner yang ditautkan.')
                    else ...[
                      Text(
                        kuliner.namaKuliner,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Kategori: ${kuliner.kategori}'),
                      Text('Alamat: ${kuliner.alamat}'),
                      Text('Jam Buka: ${kuliner.jamBuka}'),
                      Text(
                        'Harga Rata-rata: ${formatRupiah(kuliner.hargaRataRata)}',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Metadata Sinkronisasi (K7)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Versi Data: v${_data.version}'),
                    Text('Dibuat oleh: ${_data.createdBy ?? '-'}'),
                    Text('Diperbarui oleh: ${_data.updatedBy ?? '-'}'),
                    Text(
                      'Terakhir diubah: ${formatDateTimeShort(_data.updatedAt)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Ulasan Pengunjung (${_reviews.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (_loadingSocial)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_reviews.isEmpty)
              const Text('Belum ada ulasan untuk penginapan ini.')
            else
              ..._reviews.map(
                (r) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                (r['penulis'] ?? 'Pengunjung').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text('★ ${r['rating'] ?? 5}'),
                          ],
                        ),
                        if ((r['judul'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            r['judul'].toString(),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text((r['isi'] ?? '').toString()),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Tanya Jawab Pengunjung (${_qnaList.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (!_loadingSocial && _qnaList.isEmpty)
              const Text('Belum ada pertanyaan untuk penginapan ini.')
            else
              ..._qnaList.map((q) {
                final qId = int.tryParse(q['id']?.toString() ?? '') ?? 0;
                final jawaban = q['jawaban_list'] is List
                    ? (q['jawaban_list'] as List)
                          .whereType<Map<String, dynamic>>()
                          .toList()
                    : <Map<String, dynamic>>[];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                (q['nama'] ?? 'Pengunjung').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: qId > 0
                                  ? () => _jawabPertanyaan(qId)
                                  : null,
                              child: const Text('Jawab'),
                            ),
                          ],
                        ),
                        Text((q['pesan'] ?? '').toString()),
                        if (jawaban.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...jawaban.map(
                            (ans) => Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${ans['nama'] ?? 'Admin'} (${ans['role'] ?? 'user'})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Color(0xFF166534),
                                    ),
                                  ),
                                  Text((ans['isi'] ?? '').toString()),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _DetailTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
