import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../models/api_exception.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';

/// Form Create & Update Penginapan (Hotel) sesuai endpoint API CI4 `/api/v1/hotels`.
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
  late final TextEditingController _peringkatController;
  late final TextEditingController _kecamatanController;
  late final TextEditingController _alamatController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _fotoController;
  late final TextEditingController _tripadvisorController;

  String _selectedSarapan = 'Tidak';
  List<String> _kecamatanOptions = ApiConfig.kecamatanDefaults;
  int _currentVersion = 1;
  DateTime? _currentUpdatedAt;
  String? _currentUpdatedAtRaw;

  bool _loadingInitial = false;
  bool _submitting = false;
  String? _errorBanner;
  Map<String, List<String>> _fieldErrors = {};

  static const _sarapanOptions = ApiConfig.sarapanOptions;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    _namaController = TextEditingController(text: data?.namaPenginapan ?? '');
    _peringkatController = TextEditingController(
      text: data?.peringkat != null && data!.peringkat! > 0
          ? data.peringkat.toString()
          : '',
    );
    _kecamatanController = TextEditingController(
      text: data?.kecamatan ?? 'Medan Kota',
    );
    _alamatController = TextEditingController(text: data?.alamat ?? '');
    _latitudeController = TextEditingController(
      text: data?.latitude?.toString() ?? '',
    );
    _longitudeController = TextEditingController(
      text: data?.longitude?.toString() ?? '',
    );
    _fotoController = TextEditingController(text: data?.foto ?? '');
    _tripadvisorController = TextEditingController(
      text: data?.tripadvisorUrl ?? '',
    );

    _loadKecamatanOptions();
    if (data != null) {
      _applyModelToState(data);
      _loadLatestDetail();
    }
  }

  Future<void> _loadKecamatanOptions() async {
    try {
      final list = await widget.apiService.fetchKecamatan();
      if (!mounted || list.isEmpty) return;
      final merged = <String>{...list, ...ApiConfig.kecamatanDefaults}.toList();
      setState(() => _kecamatanOptions = merged);
    } catch (_) {
      // Tetap gunakan daftar default dari dataset hotels_rows_bersih.csv.
    }
  }

  void _applyModelToState(PenginapanModel data) {
    _namaController.text = data.namaPenginapan;
    _peringkatController.text =
        data.peringkat != null && data.peringkat! > 0
        ? data.peringkat.toString()
        : '';
    _kecamatanController.text = data.kecamatan;
    _alamatController.text = data.alamat;
    _latitudeController.text = data.latitude?.toString() ?? '';
    _longitudeController.text = data.longitude?.toString() ?? '';
    _fotoController.text = data.foto ?? '';
    _tripadvisorController.text = data.tripadvisorUrl ?? '';

    _selectedSarapan = _sarapanOptions.contains(data.sarapan)
        ? data.sarapan
        : 'Tidak';
    _currentVersion = data.version;
    _currentUpdatedAt = data.updatedAt;
    _currentUpdatedAtRaw = data.updatedAtRaw;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _peringkatController.dispose();
    _kecamatanController.dispose();
    _alamatController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _fotoController.dispose();
    _tripadvisorController.dispose();
    super.dispose();
  }

  Future<void> _loadLatestDetail() async {
    setState(() {
      _loadingInitial = true;
      _errorBanner = null;
    });

    try {
      final latest = await widget.apiService.fetchPenginapanDetail(
        widget.initialData!.id,
      );
      if (!mounted) return;
      setState(() {
        _applyModelToState(latest);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorBanner = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorBanner = 'Gagal memuat detail terbaru penginapan dari server.';
      });
    } finally {
      if (mounted) {
        setState(() => _loadingInitial = false);
      }
    }
  }

  String? _serverError(String field, [String? fallbackField]) {
    final errors = _fieldErrors[field];
    if (errors != null && errors.isNotEmpty) return errors.first;
    if (fallbackField != null) {
      final fallback = _fieldErrors[fallbackField];
      if (fallback != null && fallback.isNotEmpty) return fallback.first;
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _errorBanner = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) return;

    final peringkatText = _peringkatController.text.trim();
    final latText = _latitudeController.text.trim();
    final lngText = _longitudeController.text.trim();
    final fotoText = _fotoController.text.trim();
    final tripadvisorText = _tripadvisorController.text.trim();

    final payload = PenginapanModel(
      id: widget.initialData?.id ?? 0,
      peringkat: peringkatText.isEmpty ? null : int.tryParse(peringkatText),
      namaPenginapan: _namaController.text.trim(),
      kecamatan: _kecamatanController.text.trim(),
      sarapan: _selectedSarapan,
      alamat: _alamatController.text.trim(),
      latitude: latText.isEmpty ? null : double.tryParse(latText),
      longitude: lngText.isEmpty ? null : double.tryParse(lngText),
      foto: fotoText.isEmpty ? null : fotoText,
      tripadvisorUrl: tripadvisorText.isEmpty ? null : tripadvisorText,
      version: _currentVersion,
      updatedAt: _currentUpdatedAt,
      updatedAtRaw: _currentUpdatedAtRaw,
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
      await _loadLatestDetail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEdit ? 'Update Hotel (v$_currentVersion)' : 'Tambah Hotel',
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
                      labelText: 'Nama Hotel *',
                      hintText: 'Contoh: Hotel Grand Mercure Medan',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('nama', 'nama_penginapan'),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) {
                        return 'Nama hotel wajib diisi';
                      }
                      if (trimmed.length < 3) {
                        return 'Nama hotel minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _peringkatController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Peringkat (opsional)',
                      hintText: 'Contoh: 1',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('peringkat'),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return null;
                      final parsed = int.tryParse(trimmed);
                      if (parsed == null || parsed < 1) {
                        return 'Peringkat harus angka minimal 1';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _kecamatanController,
                    decoration: InputDecoration(
                      labelText: 'Kecamatan *',
                      hintText: 'Contoh: Medan Kota',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('kecamatan'),
                      suffixIcon: PopupMenuButton<String>(
                        tooltip: 'Pilih kecamatan',
                        icon: const Icon(Icons.arrow_drop_down),
                        onSelected: (val) {
                          setState(() => _kecamatanController.text = val);
                        },
                        itemBuilder: (_) => _kecamatanOptions
                            .map(
                              (k) => PopupMenuItem<String>(
                                value: k,
                                child: Text(k),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Kecamatan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: ValueKey('sarapan_$_selectedSarapan'),
                    initialValue: _selectedSarapan,
                    decoration: InputDecoration(
                      labelText: 'Sarapan *',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('sarapan'),
                    ),
                    items: _sarapanOptions
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedSarapan = val);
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
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latitudeController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Latitude (opsional)',
                            hintText: '3.5952',
                            border: const OutlineInputBorder(),
                            errorText: _serverError('latitude'),
                          ),
                          validator: (v) {
                            final trimmed = (v ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final parsed = double.tryParse(trimmed);
                            if (parsed == null || parsed < -90 || parsed > 90) {
                              return 'Harus angka -90 s.d. 90';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _longitudeController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Longitude (opsional)',
                            hintText: '98.6722',
                            border: const OutlineInputBorder(),
                            errorText: _serverError('longitude'),
                          ),
                          validator: (v) {
                            final trimmed = (v ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final parsed = double.tryParse(trimmed);
                            if (parsed == null ||
                                parsed < -180 ||
                                parsed > 180) {
                              return 'Harus angka -180 s.d. 180';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _fotoController,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: 'URL Foto (opsional)',
                      hintText: 'https://...',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('foto'),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return null;
                      if (!RegExp(r'^https?://', caseSensitive: false)
                          .hasMatch(trimmed)) {
                        return 'URL foto harus diawali http:// atau https://';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _tripadvisorController,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: 'Link TripAdvisor (opsional)',
                      hintText: 'https://www.tripadvisor.co.id/...',
                      border: const OutlineInputBorder(),
                      errorText: _serverError('link_tripadvisor', 'tripadvisor_url'),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return null;
                      if (!RegExp(r'^https?://', caseSensitive: false)
                          .hasMatch(trimmed)) {
                        return 'Link TripAdvisor harus diawali http:// atau https://';
                      }
                      return null;
                    },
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
                            : 'Simpan Hotel Baru',
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
