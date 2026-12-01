import 'package:material_ui/material_ui.dart';

import '../models/penginapan_model.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'penginapan_form_screen.dart';

/// Halaman detail Penginapan beserta informasi Kuliner terintegrasi.
class PenginapanDetailScreen extends StatefulWidget {
  final ApiService apiService;
  final PenginapanModel penginapan;

  const PenginapanDetailScreen({
    super.key,
    required this.apiService,
    required this.penginapan,
  });

  @override
  State<PenginapanDetailScreen> createState() => _PenginapanDetailScreenState();
}

class _PenginapanDetailScreenState extends State<PenginapanDetailScreen> {
  late PenginapanModel _data;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _data = widget.penginapan;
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
            IconButton(
              tooltip: 'Update Data',
              onPressed: _openEdit,
              icon: const Icon(Icons.edit),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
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
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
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
