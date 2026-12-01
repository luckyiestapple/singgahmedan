import 'package:material_ui/material_ui.dart';

import '../models/api_exception.dart';
import '../models/kuliner_model.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';

/// Form Create & Update Penginapan.
///
/// Fokus utama App 2 (Flutter): mengupdate data Penginapan yang dibuat dari
/// App 1 (Web), menautkan data Kuliner dari API Kuliner, menampilkan error
/// validasi server (422), serta menangani konflik konkurensi (409).
class PenginapanFormScreen extends StatefulWidget {
  final ApiService apiService;
  final PenginapanModel? initialData;

  const PenginapanFormScreen({
    super.key,
    required this.apiService,
    this.initialData,
  });

  bool get isEdit => initialData != null;

  @override
  State<PenginapanFormScreen> createState() => _PenginapanFormScreenState();
}

class _PenginapanFormScreenState extends State<PenginapanFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _namaController;
  late final TextEditingController _alamatController;
  late final TextEditingController _hargaController;
  late final TextEditingController _jumlahKamarController;
  late final TextEditingController _kamarTersediaController;
  late final TextEditingController _fasilitasController;
  late final TextEditingController _deskripsiController;

  String _selectedTipe = 'Hotel';
  String _selectedStatus = 'tersedia';
  int? _selectedKulinerId;
  int _currentVersion = 1;
  DateTime? _currentUpdatedAt;

  List<KulinerModel> _kulinerList = [];
  bool _loadingInitial = true;
  bool _submitting = false;
  String? _errorBanner;
  Map<String, List<String>> _fieldErrors = {};

  static const _tipeOptions = [
    'Hotel',
    'Homestay',
    'Villa',
    'Guest House',
    'Kost Eksklusif',
  ];

  static const _statusOptions = [
    ('tersedia', 'Tersedia'),
    ('penuh', 'Penuh'),
    ('perbaikan', 'Perbaikan'),
  ];

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    _namaController = TextEditingController(text: data?.namaPenginapan ?? '');
    _alamatController = TextEditingController(text: data?.alamat ?? '');
    _hargaController = TextEditingController(
      text: data != null ? data.hargaPerMalam.toString() : '',
    );
    _jumlahKamarController = TextEditingController(
      text: data != null ? data.jumlahKamar.toString() : '',
    );
    _kamarTersediaController = TextEditingController(
      text: data != null ? data.kamarTersedia.toString() : '',
    );
    _fasilitasController = TextEditingController(text: data?.fasilitas ?? '');
    _deskripsiController = TextEditingController(text: data?.deskripsi ?? '');

    if (data != null) {
      _applyModelToState(data);
    }
    _loadInitialDependencies();
  }

  void _applyModelToState(PenginapanModel data) {
    _namaController.text = data.namaPenginapan;
    _alamatController.text = data.alamat;
    _hargaController.text = data.hargaPerMalam.toString();
    _jumlahKamarController.text = data.jumlahKamar.toString();
    _kamarTersediaController.text = data.kamarTersedia.toString();
    _fasilitasController.text = data.fasilitas;
    _deskripsiController.text = data.deskripsi;

    _selectedTipe = _tipeOptions.contains(data.tipe)
        ? data.tipe
        : _tipeOptions.first;
    _selectedStatus = _statusOptions.any((e) => e.$1 == data.status)
        ? data.status
        : 'tersedia';
    _selectedKulinerId = data.kulinerId;
    _currentVersion = data.version;
    _currentUpdatedAt = data.updatedAt;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _hargaController.dispose();
    _jumlahKamarController.dispose();
    _kamarTersediaController.dispose();
    _fasilitasController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialDependencies() async {
    setState(() {
      _loadingInitial = true;
      _errorBanner = null;
    });

    try {
      final kulinersFuture = widget.apiService.fetchKuliner();
      PenginapanModel? latestPenginapan;
      if (widget.isEdit) {
        latestPenginapan = await widget.apiService.fetchPenginapanDetail(
          widget.initialData!.id,
        );
      }
      final kuliners = await kulinersFuture;
      if (!mounted) return;
      setState(() {
        _kulinerList = kuliners;
        if (latestPenginapan != null) {
          _applyModelToState(latestPenginapan);
        }
        if (_selectedKulinerId != null &&
            !_kulinerList.any((k) => k.id == _selectedKulinerId)) {
          _selectedKulinerId = null;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorBanner = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorBanner = 'Gagal memuat data referensi kuliner dari API.';
      });
    } finally {
      if (mounted) {
        setState(() => _loadingInitial = false);
      }
    }
  }

  String? _serverError(String field) {
    final errors = _fieldErrors[field];
    return (errors != null && errors.isNotEmpty) ? errors.first : null;
  }

  Future<void> _submit() async {
    setState(() {
      _errorBanner = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) return;

    final payload = PenginapanModel(
      id: widget.initialData?.id ?? 0,
      namaPenginapan: _namaController.text.trim(),
      tipe: _selectedTipe,
      alamat: _alamatController.text.trim(),
      hargaPerMalam: int.parse(_hargaController.text.trim()),
      jumlahKamar: int.parse(_jumlahKamarController.text.trim()),
      kamarTersedia: int.parse(_kamarTersediaController.text.trim()),
      status: _selectedStatus,
      fasilitas: _fasilitasController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      kulinerId: _selectedKulinerId,
      version: _currentVersion,
      updatedAt: _currentUpdatedAt,
    );

    setState(() => _submitting = true);
    try {
      if (widget.isEdit) {
        await widget.apiService.updatePenginapan(payload);
      } else {
        await widget.apiService.createPenginapan(payload);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit
                ? 'Data penginapan berhasil diperbarui & tersinkron ke App 1.'
                : 'Data penginapan baru berhasil ditambahkan.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isConflict && widget.isEdit) {
        await _showConflictDialog(e.message);
      } else {
        setState(() {
          _errorBanner = e.message;
          _fieldErrors = e.fieldErrors;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorBanner = 'Terjadi kesalahan saat menyimpan data.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _showConflictDialog(String message) async {
    final reload = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konflik Update (409)'),
        content: Text(
          '$message\n\nMuat ulang data terbaru dari server agar perubahan Anda tidak menimpa pembaruan dari App 1?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Muat Data Terbaru'),
          ),
        ],
      ),
    );

    if (reload == true) {
      await _loadInitialDependencies();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEdit
              ? 'Update Penginapan (v$_currentVersion)'
              : 'Tambah Penginapan',
        ),
      ),
      body: _loadingInitial
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_errorBanner != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _errorBanner!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                  TextFormField(
                    controller: _namaController,
                    decoration: InputDecoration(
                      labelText: 'Nama Penginapan *',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('nama_penginapan'),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama penginapan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTipe,
                    decoration: InputDecoration(
                      labelText: 'Tipe Penginapan *',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('tipe'),
                    ),
                    items: _tipeOptions
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedTipe = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _alamatController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Alamat Lengkap *',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('alamat'),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Alamat wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _hargaController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Harga per Malam (Rp) *',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('harga_per_malam'),
                    ),
                    validator: (v) {
                      final parsed = int.tryParse((v ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Masukkan harga lebih dari 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _jumlahKamarController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Jumlah Kamar *',
                            border: const OutlineInputBorder(),
                            errorText: _serverError('jumlah_kamar'),
                          ),
                          validator: (v) {
                            final parsed = int.tryParse((v ?? '').trim());
                            if (parsed == null || parsed < 1) {
                              return 'Minimal 1 kamar';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _kamarTersediaController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Kamar Tersedia *',
                            border: const OutlineInputBorder(),
                            errorText: _serverError('kamar_tersedia'),
                          ),
                          validator: (v) {
                            final tersedia = int.tryParse((v ?? '').trim());
                            final total = int.tryParse(
                              _jumlahKamarController.text.trim(),
                            );
                            if (tersedia == null || tersedia < 0) {
                              return 'Tidak boleh < 0';
                            }
                            if (total != null && tersedia > total) {
                              return 'Melebihi total kamar';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedStatus,
                    decoration: InputDecoration(
                      labelText: 'Status Ketersediaan *',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('status'),
                    ),
                    items: _statusOptions
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.$1,
                            child: Text(item.$2),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedStatus = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int?>(
                    initialValue: _selectedKulinerId,
                    decoration: InputDecoration(
                      labelText: 'Rekomendasi Kuliner Terdekat (API Kuliner)',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('kuliner_id'),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('-- Tidak ditautkan --'),
                      ),
                      ..._kulinerList.map(
                        (k) => DropdownMenuItem<int?>(
                          value: k.id,
                          child: Text('${k.namaKuliner} (${k.kategori})'),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedKulinerId = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _fasilitasController,
                    decoration: InputDecoration(
                      labelText: 'Fasilitas (contoh: WiFi, AC, Parkir)',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('fasilitas'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _deskripsiController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Deskripsi',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('deskripsi'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        _submitting
                            ? 'Menyimpan...'
                            : widget.isEdit
                            ? 'Simpan Perubahan (Update)'
                            : 'Simpan Penginapan Baru',
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
