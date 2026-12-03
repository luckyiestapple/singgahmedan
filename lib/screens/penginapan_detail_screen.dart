import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/api_exception.dart';
import '../models/kuliner_model.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'kuliner_detail_screen.dart';
import 'penginapan_form_screen.dart';

/// Halaman detail Penginapan beserta integrasi API Kuliner Terdekat.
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
  static const Color _pageBg = Color(0xFFF6F3EC);
  static const Color _brandDark = Color(0xFF0E4740);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _accentGold = Color(0xFFD9A84E);
  static const Color _accentWarm = Color(0xFFB45309);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  late PenginapanModel _data;
  bool _hasChanged = false;
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _qnaList = [];
  List<KulinerModel> _nearbyKuliner = [];
  bool _loadingSocial = true;
  bool _loadingKuliner = true;

  @override
  void initState() {
    super.initState();
    _data = widget.penginapan;
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    await Future.wait([_loadSocialData(), _loadNearbyKuliner()]);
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

  Future<void> _loadNearbyKuliner() async {
    setState(() => _loadingKuliner = true);
    try {
      final list = await widget.apiService.fetchHotelNearbyKuliner(
        _data,
        limit: 6,
      );
      if (!mounted) return;
      setState(() => _nearbyKuliner = list);
    } catch (_) {
      // Abaikan error parsial agar detail hotel tetap tampil.
    } finally {
      if (mounted) setState(() => _loadingKuliner = false);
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

  Future<void> _openGoogleMaps() async {
    final q = (_data.latitude != null && _data.longitude != null)
        ? '${_data.latitude},${_data.longitude}'
        : '${_data.namaPenginapan}, ${_data.alamat}';
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openTulisUlasanDialog() async {
    int rating = 5;
    final judulCtrl = TextEditingController();
    final isiCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Ulas ${_data.namaPenginapan}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rating',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: List.generate(5, (i) {
                      final star = i + 1;
                      return IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => setDialogState(() => rating = star),
                        icon: Icon(
                          star <= rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: const Color(0xFFF59E0B),
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: judulCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Judul Ulasan (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: isiCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Isi Ulasan',
                      hintText: 'Ceritakan pengalaman menginap Anda...',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().length < 10) {
                        return 'Ulasan minimal 10 karakter.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _brandTeal),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Kirim Ulasan'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true) {
      try {
        final msg = await widget.apiService.submitReview(
          hotelId: _data.id,
          rating: rating,
          judul: judulCtrl.text,
          isi: isiCtrl.text,
        );
        _hasChanged = true;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: _brandTeal),
          );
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
              content: Text('Gagal mengirim ulasan.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }

    judulCtrl.dispose();
    isiCtrl.dispose();
  }

  Future<void> _openAjukanPertanyaanDialog() async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Tanya ${_data.namaPenginapan}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Pertanyaan Anda',
              hintText: 'Tanyakan parkir, sarapan, lokasi, dll...',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.trim().length < 5) {
                return 'Pertanyaan minimal 5 karakter.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _brandTeal),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Kirim Pertanyaan'),
          ),
        ],
      ),
    );

    if (submitted == true) {
      try {
        final msg = await widget.apiService.submitPertanyaan(
          hotelId: _data.id,
          pertanyaan: ctrl.text,
        );
        _hasChanged = true;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: _brandTeal),
          );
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
              content: Text('Gagal mengirim pertanyaan.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }

    ctrl.dispose();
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
            style: FilledButton.styleFrom(backgroundColor: _brandTeal),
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: _brandTeal),
          );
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
          await _loadNearbyKuliner();
        }
      } catch (_) {
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      }
    }
  }

  Widget _panelCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  String _sarapanLabel(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'ya') return 'Tersedia (Ya)';
    if (lower == 'all-in') return 'Termasuk (All-In)';
    return 'Tidak Tersedia';
  }

  Color _sarapanBadgeBg(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'ya' || lower == 'all-in') {
      return const Color(0xFFDCFCE7);
    }
    return const Color(0xFFF3F4F6);
  }

  Color _sarapanBadgeFg(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'ya' || lower == 'all-in') {
      return const Color(0xFF166534);
    }
    return const Color(0xFF4B5563);
  }

  @override
  Widget build(BuildContext context) {
    final fotoUrl = _resolveFotoUrl(_data.foto);
    final hasCoords =
        _data.latitude != null &&
        _data.longitude != null &&
        (_data.latitude != 0 || _data.longitude != 0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanged);
        }
      },
      child: Scaffold(
        backgroundColor: _pageBg,
        bottomNavigationBar: widget.isAdmin
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: _openEdit,
                    style: FilledButton.styleFrom(
                      backgroundColor: _brandTeal,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.edit_note),
                    label: const Text(
                      'Update Data Penginapan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              )
            : null,
        body: RefreshIndicator(
          onRefresh: _loadAllData,
          color: _brandTeal,
          child: CustomScrollView(
            slivers: [
              // Hero Header dengan foto hotel & overlay elegan
              SliverAppBar(
                expandedHeight: 215,
                pinned: true,
                backgroundColor: _brandDark,
                foregroundColor: Colors.white,
                title: Text(
                  _data.namaPenginapan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                actions: [
                  if (widget.isAdmin)
                    IconButton(
                      tooltip: 'Update Data',
                      onPressed: _openEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.pin,
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (fotoUrl != null)
                        Image.network(
                          fotoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _heroFallbackBg(),
                        )
                      else
                        _heroFallbackBg(),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.25),
                              _brandDark.withValues(alpha: 0.88),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(height: 3, color: _accentGold),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${_data.kecamatan.toUpperCase()}, MEDAN',
                                style: const TextStyle(
                                  color: _accentGold,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _data.namaPenginapan,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (_data.rating != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _accentGold,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 14,
                                            color: Color(0xFF1C1917),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${_data.rating!.toStringAsFixed(1)}${_data.jumlahUlasan != null ? ' (${_data.jumlahUlasan} ulasan)' : ''}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF1C1917),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  _heroChip(_data.tipe),
                                  _heroChip('Sarapan: ${_data.sarapan}'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // 1. Informasi Utama Penginapan (Alamat & Sarapan)
                    _panelCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Informasi Penginapan',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: _textDark,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _DetailRow(
                            icon: Icons.location_on_outlined,
                            title: 'Alamat',
                            value: _data.alamat.isEmpty ? '-' : _data.alamat,
                          ),
                          const Divider(height: 22, color: _borderSoft),
                          _DetailRow(
                            icon: Icons.location_city_outlined,
                            title: 'Kecamatan',
                            value: _data.kecamatan,
                          ),
                          const Divider(height: 22, color: _borderSoft),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: _brandTeal.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.free_breakfast_outlined,
                                  size: 20,
                                  color: _brandTeal,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Sarapan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _sarapanBadgeBg(_data.sarapan),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _sarapanLabel(_data.sarapan),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: _sarapanBadgeFg(_data.sarapan),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (hasCoords) ...[
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                height: 170,
                                decoration: BoxDecoration(
                                  border: Border.all(color: _borderSoft),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: FlutterMap(
                                  options: MapOptions(
                                    initialCenter: LatLng(
                                      _data.latitude!,
                                      _data.longitude!,
                                    ),
                                    initialZoom: 15.5,
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName:
                                          'com.singgahmedan.app',
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          point: LatLng(
                                            _data.latitude!,
                                            _data.longitude!,
                                          ),
                                          width: 42,
                                          height: 42,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: _brandTeal,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 2.5,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.3),
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.hotel_rounded,
                                              color: Colors.white,
                                              size: 19,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _openGoogleMaps,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _brandTeal,
                                  side: const BorderSide(color: _brandTeal),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(Icons.map_outlined, size: 18),
                                label: const Text(
                                  'Buka Lokasi di Google Maps',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // 2. Integrasi API Kuliner Terdekat
                    _panelCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _accentWarm.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.restaurant_rounded,
                                  color: _accentWarm,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kuliner Terdekat',
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w800,
                                        color: _textDark,
                                      ),
                                    ),
                                    Text(
                                      'Rekomendasi dari Integrasi API Kuliner Medan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_nearbyKuliner.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _brandTeal.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '${_nearbyKuliner.length}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _brandTeal,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (_loadingKuliner)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: CircularProgressIndicator(
                                  color: _brandTeal,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            )
                          else if (_nearbyKuliner.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: _pageBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Belum ada rekomendasi kuliner terdekat untuk penginapan ini.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _textMuted,
                                ),
                              ),
                            )
                          else
                            ..._nearbyKuliner.map(_buildKulinerNearbyCard),
                        ],
                      ),
                    ),

                    // 3. Metadata Sinkronisasi (K7) — hanya untuk admin
                    if (widget.isAdmin)
                      _panelCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Metadata Sinkronisasi (K7)',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('Versi Data: v${_data.version}'),
                            Text('Dibuat oleh: ${_data.createdBy ?? '-'}'),
                            Text('Diperbarui oleh: ${_data.updatedBy ?? '-'}'),
                            Text(
                              'Terakhir diubah: ${formatDateTimeShort(_data.updatedAt)}',
                            ),
                          ],
                        ),
                      ),

                    // 4. Ulasan Pengunjung
                    _panelCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: _accentGold,
                                size: 22,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Ulasan Pengunjung (${_reviews.length})',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _textDark,
                                  ),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _openTulisUlasanDialog,
                                style: FilledButton.styleFrom(
                                  backgroundColor: _brandTeal.withValues(
                                    alpha: 0.12,
                                  ),
                                  foregroundColor: _brandTeal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.rate_review_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Tulis Ulasan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_loadingSocial)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(14),
                                child: CircularProgressIndicator(
                                  color: _brandTeal,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            )
                          else if (_reviews.isEmpty)
                            const Text(
                              'Belum ada ulasan untuk penginapan ini.',
                              style: TextStyle(fontSize: 13, color: _textMuted),
                            )
                          else
                            ...List.generate(_reviews.length, (i) {
                              final r = _reviews[i];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (i > 0)
                                    const Divider(
                                      height: 22,
                                      color: _borderSoft,
                                    ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (r['penulis'] ?? 'Pengunjung')
                                              .toString(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: _textDark,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _brandTeal,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.star_rounded,
                                              size: 13,
                                              color: _accentGold,
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              '${r['rating'] ?? 5}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if ((r['judul'] ?? '')
                                      .toString()
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      r['judul'].toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _textDark,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    (r['isi'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: _textDark,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              );
                            }),
                        ],
                      ),
                    ),

                    // 5. Tanya Jawab Pengunjung
                    _panelCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.question_answer_rounded,
                                color: _brandTeal,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tanya Jawab (${_qnaList.length})',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _textDark,
                                  ),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _openAjukanPertanyaanDialog,
                                style: FilledButton.styleFrom(
                                  backgroundColor: _brandTeal.withValues(
                                    alpha: 0.12,
                                  ),
                                  foregroundColor: _brandTeal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.add_comment_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Tanya',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (!_loadingSocial && _qnaList.isEmpty)
                            const Text(
                              'Belum ada pertanyaan untuk penginapan ini.',
                              style: TextStyle(fontSize: 13, color: _textMuted),
                            )
                          else
                            ...List.generate(_qnaList.length, (i) {
                              final q = _qnaList[i];
                              final qId =
                                  int.tryParse(q['id']?.toString() ?? '') ?? 0;
                              final jawaban = q['jawaban_list'] is List
                                  ? (q['jawaban_list'] as List)
                                        .whereType<Map<String, dynamic>>()
                                        .toList()
                                  : <Map<String, dynamic>>[];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (i > 0)
                                    const Divider(
                                      height: 22,
                                      color: _borderSoft,
                                    ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (q['nama'] ?? 'Pengunjung')
                                              .toString(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: _textDark,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: qId > 0
                                            ? () => _jawabPertanyaan(qId)
                                            : null,
                                        style: TextButton.styleFrom(
                                          foregroundColor: _brandTeal,
                                        ),
                                        child: const Text('Jawab'),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    (q['pesan'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: _textDark,
                                    ),
                                  ),
                                  if (jawaban.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    ...jawaban.map(
                                      (ans) => Container(
                                        width: double.infinity,
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF0FDF4),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFBBF7D0),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${ans['nama'] ?? 'Admin'} (${ans['role'] ?? 'user'})',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                                color: Color(0xFF166534),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              (ans['isi'] ?? '').toString(),
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: _textDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            }),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroFallbackBg() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A3832), _brandTeal, Color(0xFF1D6B60)],
        ),
      ),
    );
  }

  Widget _heroChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildKulinerNearbyCard(KulinerModel k) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _pageBg.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderSoft),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => KulinerDetailScreen(
                apiService: widget.apiService,
                kuliner: k,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _accentWarm.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.restaurant_menu_rounded,
                  color: _accentWarm,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            k.namaKuliner,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: _textDark,
                            ),
                          ),
                        ),
                        if (k.displayJarak != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              k.displayJarak!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0369A1),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      k.alamat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _textMuted),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _borderSoft),
                          ),
                          child: Text(
                            k.kategori,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _brandTeal,
                            ),
                          ),
                        ),
                        if (k.rating != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: _accentGold,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                k.rating!.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: _textDark,
                                ),
                              ),
                            ],
                          ),
                        if (k.displayHarga != '-')
                          Text(
                            k.displayHarga,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _accentWarm,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: _textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: const Color(0xFF14534B).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: const Color(0xFF14534B)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF182421),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
