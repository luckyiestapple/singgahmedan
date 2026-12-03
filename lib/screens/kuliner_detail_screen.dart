import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/kuliner_model.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'penginapan_detail_screen.dart';

/// Halaman Detail Kuliner Khas Medan — menyamai tampilan halaman detail di web Singgah Medan.
class KulinerDetailScreen extends StatefulWidget {
  final ApiService apiService;
  final KulinerModel kuliner;

  const KulinerDetailScreen({
    super.key,
    required this.apiService,
    required this.kuliner,
  });

  @override
  State<KulinerDetailScreen> createState() => _KulinerDetailScreenState();
}

class _KulinerDetailScreenState extends State<KulinerDetailScreen> {
  static const Color _pageBg = Color(0xFFF6F3EC);
  static const Color _brandDark = Color(0xFF0E4740);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _accentGold = Color(0xFFD9A84E);
  static const Color _accentWarm = Color(0xFFB45309);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  late KulinerDetailModel _detail;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _detail = KulinerDetailModel(kuliner: widget.kuliner);
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final fetched = await widget.apiService.fetchKulinerDetail(
        widget.kuliner.apiIdentifier,
      );
      if (!mounted) return;
      setState(() {
        _detail = fetched;
      });
    } catch (_) {
      // Tetap tampilkan data dasar kuliner & coba ambil hotel terdekat sebagai fallback
      try {
        final hotels = await widget.apiService.fetchPenginapan(
          kecamatan: widget.kuliner.kecamatan != '-'
              ? widget.kuliner.kecamatan
              : null,
          limit: 4,
        );
        if (!mounted) return;
        setState(() {
          _detail = KulinerDetailModel(
            kuliner: widget.kuliner,
            hotelsTerdekat: hotels.take(4).toList(),
          );
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _loadError = 'Beberapa data tambahan belum dapat dimuat.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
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

  Future<void> _launchExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka tautan eksternal.')),
      );
    }
  }

  String _googleMapsUrl(KulinerModel k) {
    if (_detail.googleMapsUrl.isNotEmpty) return _detail.googleMapsUrl;
    final q = (k.latitude != null && k.longitude != null)
        ? '${k.latitude},${k.longitude}'
        : '${k.namaKuliner}, ${k.alamat}';
    return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q)}';
  }

  String _formatIndoDate(String? raw) {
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
    final local = dt.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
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

  @override
  Widget build(BuildContext context) {
    final k = _detail.kuliner;
    final fotoUrl = _resolveFotoUrl(k.foto);
    final hasCoords =
        k.latitude != null &&
        k.longitude != null &&
        (k.latitude != 0 || k.longitude != 0);

    return Scaffold(
      backgroundColor: _pageBg,
      body: RefreshIndicator(
        onRefresh: _loadDetail,
        color: _brandTeal,
        child: CustomScrollView(
          slivers: [
            // Hero Header seperti halaman web Singgah Medan
            SliverAppBar(
              expandedHeight: 225,
              pinned: true,
              backgroundColor: _brandDark,
              foregroundColor: Colors.white,
              title: Text(
                k.namaKuliner,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (fotoUrl != null)
                      Image.network(
                        fotoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [_brandDark, _brandTeal],
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0A3832),
                              _brandTeal,
                              Color(0xFF1D6B60),
                            ],
                          ),
                        ),
                      ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            _brandDark.withValues(
                              alpha: fotoUrl != null ? 0.55 : 0.25,
                            ),
                            _brandDark.withValues(
                              alpha: fotoUrl != null ? 0.92 : 0.85,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Garis aksen emas tipis di bawah hero
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(height: 3, color: _accentGold),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (k.kecamatan.isNotEmpty && k.kecamatan != '-')
                              Text(
                                '${k.kecamatan.toUpperCase()}, MEDAN',
                                style: const TextStyle(
                                  color: _accentGold,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            const SizedBox(height: 6),
                            Text(
                              k.namaKuliner,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (k.rating != null)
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
                                          k.rating!.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1C1917),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                _heroBadge(k.kategori),
                                if (k.displayHarga != '-')
                                  _heroBadge(k.displayHarga),
                                if (_detail.infoHalal.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      _detail.infoHalal,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF166534),
                                      ),
                                    ),
                                  ),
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
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 14),
                      child: LinearProgressIndicator(
                        color: _brandTeal,
                        backgroundColor: _borderSoft,
                        minHeight: 3,
                      ),
                    ),
                  if (_loadError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _loadError!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _textMuted,
                        ),
                      ),
                    ),

                  // 1. Alamat & Lokasi Restoran + Peta Interaktif
                  _panelCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              color: _brandTeal,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Alamat & Lokasi Restoran',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: _textDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          k.alamat.isEmpty || k.alamat == '-'
                              ? 'Kota Medan, Sumatera Utara'
                              : k.alamat,
                          style: const TextStyle(
                            fontSize: 14,
                            color: _textDark,
                            height: 1.45,
                          ),
                        ),
                        if (hasCoords) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Koordinat GPS: ${k.latitude!.toStringAsFixed(6)}, ${k.longitude!.toStringAsFixed(6)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: 220,
                              decoration: BoxDecoration(
                                border: Border.all(color: _borderSoft),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: FlutterMap(
                                options: MapOptions(
                                  initialCenter: LatLng(
                                    k.latitude!,
                                    k.longitude!,
                                  ),
                                  initialZoom: 15.8,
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
                                          k.latitude!,
                                          k.longitude!,
                                        ),
                                        width: 44,
                                        height: 44,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: _accentWarm,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2.5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.3,
                                                ),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.restaurant_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 20,
                              horizontal: 14,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _borderSoft),
                            ),
                            child: const Text(
                              'Koordinat GPS belum tersedia untuk tempat kuliner ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _textMuted,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  _launchExternalUrl(_googleMapsUrl(k)),
                              style: FilledButton.styleFrom(
                                backgroundColor: _brandTeal,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.map_outlined, size: 18),
                              label: const Text('Buka di Google Maps'),
                            ),
                            if (k.url != null && k.url!.isNotEmpty)
                              OutlinedButton.icon(
                                onPressed: () => _launchExternalUrl(k.url!),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _brandTeal,
                                  side: const BorderSide(color: _brandTeal),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(Icons.open_in_new, size: 16),
                                label: const Text('Lihat di Web Kuliner'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 2. Ringkasan Kuliner (seperti sidebar web)
                  _panelCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ringkasan Kuliner',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: _textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _summaryRow('Kategori', k.kategori),
                        if (_detail.jenisMasakan.isNotEmpty)
                          _summaryRow('Jenis Masakan', _detail.jenisMasakan),
                        _summaryRow('Kisaran Harga', k.displayHarga),
                        _summaryRow('Kecamatan', k.kecamatan),
                        if (_detail.telepon.isNotEmpty)
                          _summaryRow('Telepon', _detail.telepon),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Sumber Data',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _textMuted,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _brandTeal.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'API Kelompok Kuliner',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _brandTeal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (k.syncedAt != null && k.syncedAt!.isNotEmpty)
                          _summaryRow(
                            'Terakhir Disinkronkan',
                            _formatIndoDate(k.syncedAt),
                            isLast: true,
                          ),
                      ],
                    ),
                  ),

                  // 3. Informasi & Daftar Menu (jika tersedia dari liveDetail)
                  if (_detail.deskripsi.isNotEmpty || _detail.menus.isNotEmpty)
                    _panelCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.restaurant_menu_rounded,
                                color: _accentWarm,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Informasi & Daftar Menu',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: _textDark,
                                ),
                              ),
                            ],
                          ),
                          if (_detail.deskripsi.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              _detail.deskripsi,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: _textDark,
                                height: 1.55,
                              ),
                            ),
                          ],
                          if (_detail.menus.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Divider(height: 1, color: _borderSoft),
                            ..._detail.menus.map((mn) {
                              final rawHarga = mn['harga'];
                              final numHarga = int.tryParse(
                                rawHarga?.toString() ?? '',
                              );
                              final hargaTxt = numHarga != null
                                  ? formatRupiah(numHarga)
                                  : (rawHarga?.toString() ?? '-');
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (mn['nama'] ?? '-').toString(),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: _textDark,
                                            ),
                                          ),
                                          if ((mn['kategori'] ?? '')
                                              .toString()
                                              .isNotEmpty)
                                            Text(
                                              mn['kategori'].toString(),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: _textMuted,
                                              ),
                                            ),
                                          if ((mn['deskripsi'] ?? '')
                                              .toString()
                                              .isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 2,
                                              ),
                                              child: Text(
                                                mn['deskripsi'].toString(),
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: _textMuted,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      hargaTxt,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: _brandTeal,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),

                  // 4. Ulasan Pengunjung Restoran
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
                                'Ulasan Pengunjung Restoran${_detail.ulasan.isNotEmpty ? ' (${_detail.ulasan.length})' : ''}',
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: _textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_detail.ulasan.isNotEmpty)
                          ...List.generate(_detail.ulasan.length, (i) {
                            final u = _detail.ulasan[i];
                            final nama =
                                (u['pengguna'] ?? u['penulis'] ?? 'Pengunjung')
                                    .toString();
                            final komentar = (u['komentar'] ?? '').toString();
                            final dibuat =
                                (u['dibuat'] ?? u['created_at'] ?? '')
                                    .toString();
                            final ratingVal = u['rating'];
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
                                        nama,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: _textDark,
                                        ),
                                      ),
                                    ),
                                    if (ratingVal != null)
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
                                              ratingVal.toString(),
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
                                if (komentar.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    komentar,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: _textDark,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                                if (dibuat.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatIndoDate(dibuat),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: _textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          })
                        else if (_detail.ulasanError.isNotEmpty)
                          Text(
                            'Ulasan restoran belum dapat dimuat saat ini (${_detail.ulasanError}).',
                            style: const TextStyle(
                              fontSize: 13,
                              color: _textMuted,
                            ),
                          )
                        else
                          const Text(
                            'Belum ada ulasan pengunjung untuk restoran ini.',
                            style: TextStyle(fontSize: 13, color: _textMuted),
                          ),
                      ],
                    ),
                  ),

                  // 5. Penginapan Terdekat di Sekitar Kuliner Ini
                  _panelCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.hotel_rounded,
                              color: _brandTeal,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Penginapan Terdekat di Sekitar Kuliner Ini',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: _textDark,
                                ),
                              ),
                            ),
                            if (_detail.hotelsTerdekat.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _pageBg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '${_detail.hotelsTerdekat.length} Hotel',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _brandTeal,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rekomendasi penginapan terdekat${k.kecamatan.isNotEmpty && k.kecamatan != '-' ? ' di kawasan ${k.kecamatan}' : ''}:',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _textMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (_detail.hotelsTerdekat.isEmpty)
                          const Text(
                            'Belum ada penginapan terdekat yang tercatat di kawasan ini.',
                            style: TextStyle(fontSize: 13, color: _textMuted),
                          )
                        else
                          ..._detail.hotelsTerdekat.map(_buildNearbyHotelTile),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroBadge(String text) {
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

  Widget _summaryRow(String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: _textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyHotelTile(PenginapanModel hotel) {
    final fotoUrl = _resolveFotoUrl(hotel.foto);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _pageBg.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderSoft),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PenginapanDetailScreen(
                apiService: widget.apiService,
                penginapan: hotel,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: fotoUrl != null
                    ? Image.network(
                        fotoUrl,
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _hotelPlaceholder(),
                      )
                    : _hotelPlaceholder(),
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
                            hotel.kecamatan.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _brandTeal,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        if (hotel.displayJarak != null)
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
                              hotel.displayJarak!,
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
                      hotel.namaPenginapan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hotel.alamat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _textMuted),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (hotel.rating != null) ...[
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: _accentGold,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            hotel.rating!.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          'Sarapan: ${hotel.sarapan}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hotelPlaceholder() {
    return Container(
      width: 68,
      height: 68,
      color: _borderSoft,
      alignment: Alignment.center,
      child: const Icon(Icons.hotel_outlined, color: _brandTeal),
    );
  }
}

