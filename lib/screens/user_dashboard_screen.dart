import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/api_exception.dart';
import '../models/kuliner_model.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import 'kuliner_detail_screen.dart';
import 'penginapan_detail_screen.dart';

class UserDashboardScreen extends StatefulWidget {
  final AuthSession session;
  final ApiService apiService;

  const UserDashboardScreen({
    super.key,
    required this.session,
    required this.apiService,
  });

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  static const Color _pageBg = Color(0xFFF6F3EC);
  static const Color _brandDark = Color(0xFF0E4740);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _accentGold = Color(0xFFD9A84E);
  static const Color _accentWarm = Color(0xFFB45309);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  int _tabIndex = 0;
  String? _akunView = 'menu';
  bool _isLoading = true;
  String? _errorMsg;

  // Jelajah & Filter Penginapan
  final TextEditingController _searchController = TextEditingController();
  List<PenginapanModel> _hotels = [];
  List<String> _kecamatanList = [];
  String _selectedKecamatan = '';
  String _selectedSarapan = '';
  String _selectedSort = 'acak';
  bool _loadingHotels = false;

  // Kuliner
  final TextEditingController _kulinerSearchController =
      TextEditingController();
  List<KulinerModel> _kulinerList = [];
  String _selectedKulinerKategori = '';

  // Peta Interaktif
  final MapController _mapController = MapController();
  PenginapanModel? _selectedMapHotel;
  KulinerModel? _selectedMapKuliner;
  String _mapFilter = 'semua';
  double _mapZoom = 12.6;

  // Notifikasi
  int _unreadNotifCount = 0;
  List<Map<String, dynamic>> _notifItems = [];

  // Dashboard User (/akun)
  Set<int> _favoriteIds = {};
  List<PenginapanModel> _favoritList = [];
  List<Map<String, dynamic>> _ulasanList = [];
  List<Map<String, dynamic>> _pesanList = [];

  // Form Profil
  final _profileFormKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();
  final _kotaAsalController = TextEditingController();
  final _tglLahirController = TextEditingController();
  final _pwLamaController = TextEditingController();
  final _pwBaruController = TextEditingController();
  final _pwKonfController = TextEditingController();
  String _jenisKelamin = '';
  bool _savingProfile = false;
  bool? _obscurePwLama = true;
  bool? _obscurePwBaru = true;
  bool? _obscurePwKonf = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _kulinerSearchController.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _kotaAsalController.dispose();
    _tglLahirController.dispose();
    _pwLamaController.dispose();
    _pwBaruController.dispose();
    _pwKonfController.dispose();
    super.dispose();
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  String? _resolveFotoUrl(String? raw) {
    final f = (raw ?? '').trim();
    if (f.isEmpty) return null;
    if (f.startsWith('http://') || f.startsWith('https://')) return f;
    final base = widget.session.baseUrl.replaceFirst(
      RegExp(r'/api(/v1)?$'),
      '',
    );
    final path = f.startsWith('/') ? f : '/$f';
    return '$base$path';
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFDC2626) : _brandTeal,
      ),
    );
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      final results = await Future.wait([
        widget.apiService.fetchUserDashboard(),
        widget.apiService.fetchPenginapan(
          search: _searchController.text.trim(),
          kecamatan: _selectedKecamatan,
          sarapan: _selectedSarapan,
          sort: _selectedSort == 'acak' ? null : _selectedSort,
        ),
        widget.apiService.fetchKecamatan().catchError((_) => <String>[]),
        widget.apiService.fetchKuliner().catchError((_) => <KulinerModel>[]),
        widget.apiService.fetchNotifikasi().catchError(
          (_) => <String, dynamic>{},
        ),
      ]);

      final dash = results[0] as Map<String, dynamic>;
      final hotels = List<PenginapanModel>.from(
        results[1] as List<PenginapanModel>,
      );
      if (_selectedSort == 'acak') {
        hotels.shuffle();
      }
      final kecList = results[2] as List<String>;
      final kulList = results[3] as List<KulinerModel>;
      final notifData = results[4] as Map<String, dynamic>;

      final userMap = dash['user'] is Map<String, dynamic>
          ? dash['user'] as Map<String, dynamic>
          : <String, dynamic>{};

      final favIdsRaw = dash['favorite_ids'] is List
          ? dash['favorite_ids'] as List
          : const [];
      final favRaw = dash['favorit'] is List
          ? dash['favorit'] as List
          : const [];
      final ulasanRaw = dash['ulasan'] is List
          ? dash['ulasan'] as List
          : const [];
      final pesanRaw = dash['pesan'] is List ? dash['pesan'] as List : const [];
      final notifRaw = notifData['items'] is List
          ? notifData['items'] as List
          : const [];

      if (!mounted) return;
      setState(() {
        _hotels = hotels;
        _kecamatanList = kecList;
        _kulinerList = kulList;
        _unreadNotifCount = _toInt(notifData['unread_count']);
        _notifItems = notifRaw.whereType<Map<String, dynamic>>().toList();

        _favoriteIds = favIdsRaw.map(_toInt).where((e) => e > 0).toSet();
        _favoritList = favRaw
            .whereType<Map<String, dynamic>>()
            .map(PenginapanModel.fromJson)
            .toList();
        _ulasanList = ulasanRaw.whereType<Map<String, dynamic>>().toList();
        _pesanList = pesanRaw.whereType<Map<String, dynamic>>().toList();

        _namaController.text =
            (userMap['nama'] ?? widget.session.user?.name ?? '').toString();
        _emailController.text =
            (userMap['email'] ?? widget.session.user?.email ?? '').toString();
        _noHpController.text = (userMap['no_hp'] ?? '').toString();
        _kotaAsalController.text = (userMap['kota_asal'] ?? '').toString();
        _tglLahirController.text = (userMap['tanggal_lahir'] ?? '').toString();
        final jkRaw = (userMap['jenis_kelamin'] ?? '').toString().trim();
        final jk = switch (jkRaw) {
          'L' || 'Laki-laki' => 'Laki-laki',
          'P' || 'Perempuan' => 'Perempuan',
          _ => '',
        };
        _jenisKelamin = jk;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMsg = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMsg = 'Gagal memuat data dashboard pengguna dari server.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _searchHotels() async {
    setState(() => _loadingHotels = true);
    try {
      final list = List<PenginapanModel>.from(
        await widget.apiService.fetchPenginapan(
          search: _searchController.text.trim(),
          kecamatan: _selectedKecamatan,
          sarapan: _selectedSarapan,
          sort: _selectedSort == 'acak' ? null : _selectedSort,
        ),
      );
      if (_selectedSort == 'acak') {
        list.shuffle();
      }
      if (!mounted) return;
      setState(() => _hotels = list);
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) {
        setState(() => _loadingHotels = false);
      }
    }
  }

  Future<void> _openNotifikasiDialog() async {
    if (_unreadNotifCount > 0) {
      widget.apiService.bacaNotifikasi().catchError((_) {});
      setState(() => _unreadNotifCount = 0);
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Notifikasi Balasan QnA'),
        content: SizedBox(
          width: 380,
          child: _notifItems.isEmpty
              ? const Text('Belum ada notifikasi balasan.')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: _notifItems.length,
                  separatorBuilder: (_, _) => const Divider(height: 16),
                  itemBuilder: (_, i) {
                    final n = _notifItems[i];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (n['hotel_nama'] ?? 'Hotel').toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tanya: ${(n['pertanyaan'] ?? '').toString()}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${n['penjawab'] ?? 'Admin'}: ${(n['balasan'] ?? '').toString()}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFavorit(PenginapanModel hotel) async {
    try {
      final res = await widget.apiService.toggleFavorit(hotel.id);
      _showSnack(res.message);
      await _loadAll();
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _openDetail(PenginapanModel hotel) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PenginapanDetailScreen(
          apiService: widget.apiService,
          penginapan: hotel,
          isAdmin: false,
        ),
      ),
    );
    await _loadAll();
  }

  Future<void> _openKulinerDetail(KulinerModel kuliner) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => KulinerDetailScreen(
          apiService: widget.apiService,
          kuliner: kuliner,
        ),
      ),
    );
  }

  Future<void> _openReviewDialog(
    PenginapanModel hotel, {
    Map<String, dynamic>? existing,
  }) async {
    int rating = existing != null ? _toInt(existing['rating']).clamp(1, 5) : 5;
    final judulCtrl = TextEditingController(
      text: (existing?['judul'] ?? '').toString(),
    );
    final isiCtrl = TextEditingController(
      text: (existing?['isi'] ?? '').toString(),
    );
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Ulas ${hotel.namaPenginapan}' : 'Edit Ulasan',
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rating'),
                  const SizedBox(height: 4),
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
                          size: 30,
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
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true) {
      try {
        final msg = existing == null
            ? await widget.apiService.submitReview(
                hotelId: hotel.id,
                rating: rating,
                judul: judulCtrl.text,
                isi: isiCtrl.text,
              )
            : await widget.apiService.updateReview(
                id: _toInt(existing['id']),
                rating: rating,
                judul: judulCtrl.text,
                isi: isiCtrl.text,
              );
        _showSnack(msg);
        await _loadAll();
      } on ApiException catch (e) {
        _showSnack(e.message, isError: true);
      }
    }

    judulCtrl.dispose();
    isiCtrl.dispose();
  }

  Future<void> _hapusUlasan(int reviewId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Ulasan'),
        content: const Text('Yakin ingin menghapus ulasan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final msg = await widget.apiService.deleteReview(reviewId);
      _showSnack(msg);
      await _loadAll();
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _openTanyaDialog(PenginapanModel hotel) async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tanya ${hotel.namaPenginapan}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Pertanyaan Anda',
              hintText: 'Tanyakan fasilitas, parkir, sarapan, dll...',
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
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    if (submitted == true) {
      try {
        final msg = await widget.apiService.submitPertanyaan(
          hotelId: hotel.id,
          pertanyaan: ctrl.text,
        );
        _showSnack(msg);
        await _loadAll();
      } on ApiException catch (e) {
        _showSnack(e.message, isError: true);
      }
    }

    ctrl.dispose();
  }

  Future<void> _editPertanyaan(Map<String, dynamic> item) async {
    final id = _toInt(item['id']);
    final ctrl = TextEditingController(text: (item['pesan'] ?? '').toString());
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Pertanyaan'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(border: OutlineInputBorder()),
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
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true) {
      try {
        final msg = await widget.apiService.updatePertanyaan(
          id: id,
          pertanyaan: ctrl.text,
        );
        _showSnack(msg);
        await _loadAll();
      } on ApiException catch (e) {
        _showSnack(e.message, isError: true);
      }
    }
    ctrl.dispose();
  }

  Future<void> _hapusPertanyaan(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pertanyaan'),
        content: const Text('Yakin ingin menghapus pertanyaan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final msg = await widget.apiService.deletePertanyaan(id);
      _showSnack(msg);
      await _loadAll();
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    setState(() => _savingProfile = true);
    try {
      final msg = await widget.apiService.updateUserProfile(
        nama: _namaController.text,
        email: _emailController.text,
        noHp: _noHpController.text,
        jenisKelamin: _jenisKelamin,
        tanggalLahir: _tglLahirController.text,
        kotaAsal: _kotaAsalController.text,
        passwordLama: _pwLamaController.text,
        passwordBaru: _pwBaruController.text,
        passwordKonfirmasi: _pwKonfController.text,
      );
      _pwLamaController.clear();
      _pwBaruController.clear();
      _pwKonfController.clear();
      _showSnack(msg);
      await _loadAll();
    } on ApiException catch (e) {
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) {
        setState(() => _savingProfile = false);
      }
    }
  }

  Future<void> _pickTanggalLahir() async {
    final now = DateTime.now();
    final initial =
        DateTime.tryParse(_tglLahirController.text.trim()) ??
        DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1930),
      lastDate: now,
    );
    if (picked != null) {
      final mm = picked.month.toString().padLeft(2, '0');
      final dd = picked.day.toString().padLeft(2, '0');
      final iso = '${picked.year}-$mm-$dd';
      setState(() {
        _tglLahirController.text = iso;
      });
    }
  }

  String _formatTanggalIndo(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final dt = DateTime.tryParse(trimmed);
    if (dt == null) return trimmed;
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _brandTeal),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.apiService.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;

    return PopScope(
      canPop: !(_tabIndex == 4 && (_akunView ?? 'menu') != 'menu'),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tabIndex == 4 && (_akunView ?? 'menu') != 'menu') {
          setState(() => _akunView = 'menu');
        }
      },
      child: Scaffold(
        backgroundColor: _pageBg,
        appBar: AppBar(
          backgroundColor: _brandTeal,
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Singgah Medan',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
              Text(
                'Halo, ${user?.name ?? 'Pengunjung'}',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: _openNotifikasiDialog,
              icon: Badge(
                isLabelVisible: _unreadNotifCount > 0,
                label: Text('$_unreadNotifCount'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _loadAll,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMsg != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Color(0xFFDC2626),
                      ),
                      const SizedBox(height: 12),
                      Text(_errorMsg!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _loadAll,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : IndexedStack(
                index: _tabIndex,
                children: [
                  _buildJelajahTab(),
                  _buildKulinerTab(),
                  _buildPetaTab(),
                  _buildFavoritTab(),
                  _buildAkunTab(),
                ],
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (i) {
            setState(() {
              if (i == 4 && _tabIndex == 4) {
                _akunView = 'menu';
              }
              _tabIndex = i;
            });
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Jelajah',
            ),
            const NavigationDestination(
              icon: Icon(Icons.restaurant_outlined),
              selectedIcon: Icon(Icons.restaurant),
              label: 'Kuliner',
            ),
            const NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Peta',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: _favoritList.isNotEmpty,
                label: Text('${_favoritList.length}'),
                child: const Icon(Icons.favorite_outline),
              ),
              selectedIcon: const Icon(Icons.favorite),
              label: 'Favorit',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJelajahTab() {
    return Column(
      children: [
        // Hero banner + Search bar elegan
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_brandDark, _brandTeal],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Temukan Penginapan Terbaik',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Jelajahi hotel & penginapan pilihan di Kota Medan',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _accentGold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_hotels.length} Hotel',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1C1917),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchHotels(),
                  decoration: InputDecoration(
                    hintText: 'Cari nama hotel atau kecamatan...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _brandTeal,
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_searchController.text.isNotEmpty)
                          IconButton(
                            onPressed: () {
                              _searchController.clear();
                              _searchHotels();
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: _textMuted,
                            ),
                          ),
                        IconButton(
                          onPressed: _searchHotels,
                          icon: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _brandTeal,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Filter bar bergaya pill
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              _filterPillContainer(
                child: DropdownButton<String>(
                  value: _selectedKecamatan,
                  hint: const Text('Kecamatan'),
                  underline: const SizedBox.shrink(),
                  isDense: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: _brandTeal,
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Semua Kecamatan'),
                    ),
                    ..._kecamatanList.map(
                      (k) => DropdownMenuItem(value: k, child: Text(k)),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedKecamatan = v ?? '');
                    _searchHotels();
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                avatar: Icon(
                  Icons.free_breakfast_outlined,
                  size: 16,
                  color: _selectedSarapan == 'ya' ? Colors.white : _brandTeal,
                ),
                label: Text(
                  'Sarapan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _selectedSarapan == 'ya' ? Colors.white : _textDark,
                  ),
                ),
                selected: _selectedSarapan == 'ya',
                selectedColor: _brandTeal,
                checkmarkColor: Colors.white,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: _selectedSarapan == 'ya' ? _brandTeal : _borderSoft,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onSelected: (sel) {
                  setState(() => _selectedSarapan = sel ? 'ya' : '');
                  _searchHotels();
                },
              ),
              const SizedBox(width: 8),
              _filterPillContainer(
                child: DropdownButton<String>(
                  value: _selectedSort,
                  underline: const SizedBox.shrink(),
                  isDense: true,
                  icon: const Icon(
                    Icons.sort_rounded,
                    size: 18,
                    color: _brandTeal,
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'acak', child: Text('Acak')),
                    DropdownMenuItem(
                      value: 'rating',
                      child: Text('Rating Tertinggi'),
                    ),
                    DropdownMenuItem(
                      value: 'ulasan',
                      child: Text('Ulasan Terbanyak'),
                    ),
                    DropdownMenuItem(value: 'nama', child: Text('Nama A-Z')),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedSort = v ?? 'acak');
                    _searchHotels();
                  },
                ),
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(
                  Icons.shuffle_rounded,
                  size: 16,
                  color: _brandTeal,
                ),
                label: const Text(
                  'Acak Ulang',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                ),
                backgroundColor: Colors.white,
                side: const BorderSide(color: _borderSoft),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onPressed: () {
                  setState(() {
                    _selectedSort = 'acak';
                    _hotels = List<PenginapanModel>.from(_hotels)..shuffle();
                  });
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingHotels
              ? const Center(
                  child: CircularProgressIndicator(color: _brandTeal),
                )
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  color: _brandTeal,
                  child: _hotels.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            Icon(
                              Icons.hotel_outlined,
                              size: 52,
                              color: _textMuted,
                            ),
                            SizedBox(height: 10),
                            Center(
                              child: Text(
                                'Belum ada data penginapan ditemukan.',
                                style: TextStyle(color: _textMuted),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: _hotels.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, i) => _buildHotelCard(_hotels[i]),
                        ),
                ),
        ),
      ],
    );
  }

  Widget _filterPillContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSoft),
      ),
      child: child,
    );
  }

  Widget _buildKulinerTab() {
    final query = _kulinerSearchController.text.trim().toLowerCase();
    final categories = _kulinerList
        .map((k) => k.kategori.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final filtered = _kulinerList.where((k) {
      final matchCat =
          _selectedKulinerKategori.isEmpty ||
          k.kategori.trim() == _selectedKulinerKategori;
      final matchQuery =
          query.isEmpty ||
          k.namaKuliner.toLowerCase().contains(query) ||
          k.kategori.toLowerCase().contains(query) ||
          k.kecamatan.toLowerCase().contains(query) ||
          k.alamat.toLowerCase().contains(query);
      return matchCat && matchQuery;
    }).toList();

    return Column(
      children: [
        // Hero banner Kuliner
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_brandDark, _brandTeal],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kuliner Khas Medan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ketuk tempat makan untuk melihat lokasi, ulasan & hotel terdekat',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _accentGold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${filtered.length} Tempat',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1C1917),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _kulinerSearchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari kuliner khas Medan, kategori, alamat...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _brandTeal,
                    ),
                    suffixIcon: _kulinerSearchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _kulinerSearchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: _textMuted,
                            ),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Chip filter kategori kuliner
        if (categories.isNotEmpty)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Semua'),
                    selected: _selectedKulinerKategori.isEmpty,
                    selectedColor: _brandTeal,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _selectedKulinerKategori.isEmpty
                          ? Colors.white
                          : _textDark,
                    ),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: _selectedKulinerKategori.isEmpty
                          ? _brandTeal
                          : _borderSoft,
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedKulinerKategori = ''),
                  ),
                ),
                ...categories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: _selectedKulinerKategori == cat,
                      selectedColor: _brandTeal,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _selectedKulinerKategori == cat
                            ? Colors.white
                            : _textDark,
                      ),
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: _selectedKulinerKategori == cat
                            ? _brandTeal
                            : _borderSoft,
                      ),
                      onSelected: (_) => setState(
                        () => _selectedKulinerKategori =
                            _selectedKulinerKategori == cat ? '' : cat,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadAll,
            color: _brandTeal,
            child: filtered.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Icon(
                        Icons.restaurant_outlined,
                        size: 52,
                        color: _textMuted,
                      ),
                      SizedBox(height: 10),
                      Center(
                        child: Text(
                          'Belum ada data kuliner ditemukan.',
                          style: TextStyle(color: _textMuted),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _buildKulinerCard(filtered[i]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildKulinerCard(KulinerModel k) {
    final fotoUrl = _resolveFotoUrl(k.foto);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openKulinerDetail(k),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: fotoUrl != null
                        ? Image.network(
                            fotoUrl,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _kulinerIconBox(),
                          )
                        : _kulinerIconBox(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _brandTeal.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    k.kategori,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: _brandTeal,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (k.rating != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 14,
                                      color: Color(0xFFD97706),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      k.rating!.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          k.namaKuliner,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: _textDark,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: _textMuted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                k.alamat,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: _textMuted,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: _borderSoft),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (k.displayHarga != '-')
                          Text(
                            k.displayHarga,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: _accentWarm,
                            ),
                          )
                        else if (k.kecamatan.isNotEmpty && k.kecamatan != '-')
                          Text(
                            k.kecamatan,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                              color: _textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat Detail',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _brandTeal,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: _brandTeal,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kulinerIconBox() {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accentWarm.withValues(alpha: 0.18),
            _accentGold.withValues(alpha: 0.22),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(
        Icons.restaurant_menu_rounded,
        color: _accentWarm,
        size: 30,
      ),
    );
  }

  Widget _buildPetaTab() {
    final mappedHotels = _hotels
        .where(
          (h) =>
              h.latitude != null &&
              h.longitude != null &&
              (h.latitude != 0 || h.longitude != 0),
        )
        .toList();
    final mappedKuliner = _kulinerList
        .where(
          (k) =>
              k.latitude != null &&
              k.longitude != null &&
              (k.latitude != 0 || k.longitude != 0),
        )
        .toList();

    final showHotels = _mapFilter == 'semua' || _mapFilter == 'hotel';
    final showKuliner = _mapFilter == 'semua' || _mapFilter == 'kuliner';

    if (mappedHotels.isEmpty && mappedKuliner.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada lokasi dengan koordinat peta.',
          style: TextStyle(color: _textMuted),
        ),
      );
    }

    PenginapanModel? activeHotel = _selectedMapHotel;
    KulinerModel? activeKuliner = _selectedMapKuliner;
    if (activeHotel == null && activeKuliner == null) {
      if (showHotels && mappedHotels.isNotEmpty) {
        activeHotel = mappedHotels.first;
      } else if (showKuliner && mappedKuliner.isNotEmpty) {
        activeKuliner = mappedKuliner.first;
      }
    }

    final initialCenter = activeHotel != null
        ? LatLng(activeHotel.latitude!, activeHotel.longitude!)
        : activeKuliner != null
            ? LatLng(activeKuliner.latitude!, activeKuliner.longitude!)
            : const LatLng(3.5952, 98.6722);

    final markers = <Marker>[];

    if (showKuliner) {
      for (final k in mappedKuliner) {
        final isSel =
            activeKuliner != null &&
            activeKuliner.apiIdentifier == k.apiIdentifier;
        markers.add(
          Marker(
            point: LatLng(k.latitude!, k.longitude!),
            width: isSel ? 44 : 34,
            height: isSel ? 44 : 34,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedMapKuliner = k;
                  _selectedMapHotel = null;
                });
                _mapController.move(
                  LatLng(k.latitude!, k.longitude!),
                  _mapZoom < 14 ? 14.5 : _mapZoom,
                );
              },
              child: Tooltip(
                message: k.namaKuliner,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFFE11D48) : _accentWarm,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: isSel ? 3 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: isSel ? 10 : 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.restaurant_rounded,
                    color: Colors.white,
                    size: isSel ? 20 : 15,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    if (showHotels) {
      for (final h in mappedHotels) {
        final isSel = activeHotel != null && activeHotel.id == h.id;
        markers.add(
          Marker(
            point: LatLng(h.latitude!, h.longitude!),
            width: isSel ? 46 : 36,
            height: isSel ? 46 : 36,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedMapHotel = h;
                  _selectedMapKuliner = null;
                });
                _mapController.move(
                  LatLng(h.latitude!, h.longitude!),
                  _mapZoom < 14 ? 14.5 : _mapZoom,
                );
              },
              child: Tooltip(
                message: h.namaPenginapan,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFFE11D48) : _brandTeal,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: isSel ? 3 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: isSel ? 10 : 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.hotel_rounded,
                    color: Colors.white,
                    size: isSel ? 21 : 16,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: _mapZoom,
            minZoom: 10,
            maxZoom: 18.5,
            onPositionChanged: (camera, _) {
              _mapZoom = camera.zoom;
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.singgahmedan.app',
            ),
            MarkerLayer(markers: markers),
          ],
        ),

        // Filter mengambang di bagian atas peta
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _mapFilterChip(
                  label: 'Semua (${mappedHotels.length + mappedKuliner.length})',
                  value: 'semua',
                  icon: Icons.layers_outlined,
                ),
                const SizedBox(width: 8),
                _mapFilterChip(
                  label: 'Penginapan (${mappedHotels.length})',
                  value: 'hotel',
                  icon: Icons.hotel_rounded,
                  dotColor: _brandTeal,
                ),
                const SizedBox(width: 8),
                _mapFilterChip(
                  label: 'Kuliner (${mappedKuliner.length})',
                  value: 'kuliner',
                  icon: Icons.restaurant_rounded,
                  dotColor: _accentWarm,
                ),
              ],
            ),
          ),
        ),

        // Tombol kontrol zoom & pusatkan peta di kanan
        Positioned(
          right: 12,
          bottom: 130,
          child: Column(
            children: [
              _mapControlButton(
                icon: Icons.add_rounded,
                tooltip: 'Perbesar',
                onTap: () {
                  final next = (_mapZoom + 1).clamp(10.0, 18.5);
                  _mapController.move(_mapController.camera.center, next);
                },
              ),
              const SizedBox(height: 8),
              _mapControlButton(
                icon: Icons.remove_rounded,
                tooltip: 'Perkecil',
                onTap: () {
                  final next = (_mapZoom - 1).clamp(10.0, 18.5);
                  _mapController.move(_mapController.camera.center, next);
                },
              ),
              const SizedBox(height: 8),
              _mapControlButton(
                icon: Icons.my_location_rounded,
                tooltip: 'Pusatkan ke Medan',
                onTap: () {
                  _mapController.move(const LatLng(3.5952, 98.6722), 12.6);
                },
              ),
            ],
          ),
        ),

        // Kartu pratinjau mengambang di bawah
        if (activeHotel != null || activeKuliner != null)
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _borderSoft),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: activeHotel != null
                  ? _buildMapHotelPreview(activeHotel)
                  : _buildMapKulinerPreview(activeKuliner!),
            ),
          ),
      ],
    );
  }

  Widget _mapFilterChip({
    required String label,
    required String value,
    required IconData icon,
    Color? dotColor,
  }) {
    final selected = _mapFilter == value;
    return Material(
      color: selected ? _brandTeal : Colors.white,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => setState(() {
          _mapFilter = value;
          if (value == 'hotel') _selectedMapKuliner = null;
          if (value == 'kuliner') _selectedMapHotel = null;
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : (dotColor ?? _brandTeal),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : _textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mapControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: _brandTeal, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildMapHotelPreview(PenginapanModel hotel) {
    final fotoUrl = _resolveFotoUrl(hotel.foto);
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: fotoUrl != null
              ? Image.network(
                  fotoUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 60,
                    height: 60,
                    color: _brandTeal.withValues(alpha: 0.12),
                    child: const Icon(Icons.hotel_rounded, color: _brandTeal),
                  ),
                )
              : Container(
                  width: 60,
                  height: 60,
                  color: _brandTeal.withValues(alpha: 0.12),
                  child: const Icon(Icons.hotel_rounded, color: _brandTeal),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hotel.namaPenginapan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${hotel.kecamatan} • Sarapan: ${hotel.sarapan}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: _textMuted),
              ),
              if (hotel.rating != null) ...[
                const SizedBox(height: 3),
                Row(
                  children: [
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
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => _openDetail(hotel),
          style: FilledButton.styleFrom(
            backgroundColor: _brandTeal,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          child: const Text(
            'Detail',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildMapKulinerPreview(KulinerModel kuliner) {
    return Row(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: _accentWarm.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.restaurant_rounded,
            color: _accentWarm,
            size: 28,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                kuliner.namaKuliner,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${kuliner.kategori} • ${kuliner.kecamatan}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: _textMuted),
              ),
              if (kuliner.displayHarga != '-') ...[
                const SizedBox(height: 3),
                Text(
                  kuliner.displayHarga,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _accentWarm,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => _openKulinerDetail(kuliner),
          style: FilledButton.styleFrom(
            backgroundColor: _accentWarm,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          child: const Text(
            'Detail',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildFavoritTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: _favoritList.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 60),
                const Icon(Icons.favorite_border, size: 56, color: _textMuted),
                const SizedBox(height: 12),
                const Text(
                  'Belum ada hotel favorit.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ketuk ikon hati pada kartu hotel di tab Jelajah untuk menyimpannya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _textMuted),
                ),
                const SizedBox(height: 16),
                Center(
                  child: FilledButton(
                    onPressed: () => setState(() => _tabIndex = 0),
                    child: const Text('Jelajahi Penginapan'),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _favoritList.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _buildHotelCard(_favoritList[i]),
            ),
    );
  }

  Widget _buildHotelCard(PenginapanModel hotel) {
    final isFav = _favoriteIds.contains(hotel.id);
    final fotoUrl = _resolveFotoUrl(hotel.foto);
    final hasBreakfast = hotel.sarapan.toLowerCase() != 'tidak';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openDetail(hotel),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner foto hotel dengan rating & tombol favorit mengambang
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  child: fotoUrl != null
                      ? Image.network(
                          fotoUrl,
                          width: double.infinity,
                          height: 112,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _hotelCoverPlaceholder(),
                        )
                      : _hotelCoverPlaceholder(),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(17),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.12),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                ),
                // Badge Kecamatan kiri atas
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _brandDark.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 13,
                          color: _accentGold,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          hotel.kecamatan,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Tombol favorit kanan atas
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.92),
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 38,
                        minHeight: 38,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip: isFav ? 'Hapus dari favorit' : 'Simpan favorit',
                      onPressed: () => _toggleFavorit(hotel),
                      icon: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                        color: isFav ? const Color(0xFFE11D48) : _textMuted,
                      ),
                    ),
                  ),
                ),
                // Badge rating kiri bawah foto
                if (hotel.rating != null)
                  Positioned(
                    bottom: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _accentGold,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: Color(0xFF1C1917),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            hotel.rating!.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1C1917),
                            ),
                          ),
                          if (hotel.jumlahUlasan != null)
                            Text(
                              ' (${hotel.jumlahUlasan})',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF44403C),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            // Konten informasi hotel
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hotel.namaPenginapan,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: _textDark,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.place_outlined,
                          size: 15,
                          color: _textMuted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          hotel.alamat,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _textMuted,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: hasBreakfast
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.free_breakfast_outlined,
                          size: 14,
                          color: hasBreakfast
                              ? const Color(0xFF166534)
                              : const Color(0xFF4B5563),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Sarapan: ${hotel.sarapan}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: hasBreakfast
                                ? const Color(0xFF166534)
                                : const Color(0xFF4B5563),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: _borderSoft),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _openReviewDialog(hotel),
                        style: TextButton.styleFrom(
                          foregroundColor: _brandTeal,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        icon: const Icon(Icons.rate_review_outlined, size: 17),
                        label: const Text(
                          'Ulas',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _openTanyaDialog(hotel),
                        style: TextButton.styleFrom(
                          foregroundColor: _brandTeal,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        icon: const Icon(
                          Icons.question_answer_outlined,
                          size: 17,
                        ),
                        label: const Text(
                          'Tanya',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Spacer(),
                      FilledButton.tonal(
                        onPressed: () => _openDetail(hotel),
                        style: FilledButton.styleFrom(
                          backgroundColor: _brandTeal.withValues(alpha: 0.12),
                          foregroundColor: _brandTeal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Lihat Detail',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hotelCoverPlaceholder() {
    return Container(
      width: double.infinity,
      height: 112,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_brandDark, _brandTeal],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.hotel_rounded,
        size: 38,
        color: Colors.white.withValues(alpha: 0.45),
      ),
    );
  }

  Widget _buildAkunTab() {
    return switch (_akunView ?? 'menu') {
      'profil' => _buildProfileForm(),
      'ulasan' => _buildUlasanList(),
      'qna' => _buildQnaList(),
      _ => _buildAkunMenu(),
    };
  }

  Widget _akunCenteredBody({required Widget child}) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: child,
      ),
    );
  }

  Widget _buildSubPageHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: () => setState(() => _akunView = 'menu'),
            style: TextButton.styleFrom(
              foregroundColor: _brandTeal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text(
              'Kembali',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAkunMenu() {
    final nama = _namaController.text.trim().isNotEmpty
        ? _namaController.text.trim()
        : (widget.session.user?.name ?? 'Pengunjung');
    final email = _emailController.text.trim().isNotEmpty
        ? _emailController.text.trim()
        : (widget.session.user?.email ?? '-');
    final initial = nama.isNotEmpty ? nama[0].toUpperCase() : 'P';
    final kota = _kotaAsalController.text.trim();
    final noHp = _noHpController.text.trim();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _akunCenteredBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _borderSoft),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: _brandTeal,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Georgia',
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nama,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: _textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: _textMuted,
                                  ),
                                ),
                                if (kota.isNotEmpty || noHp.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      if (kota.isNotEmpty) kota,
                                      if (noHp.isNotEmpty) noHp,
                                    ].join(' · '),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: _textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24, color: _borderSoft),
                      Row(
                        children: [
                          _akunStatItem(
                            label: 'Favorit',
                            value: '${_favoritList.length}',
                            onTap: () => setState(() => _tabIndex = 3),
                          ),
                          _akunStatDivider(),
                          _akunStatItem(
                            label: 'Ulasan',
                            value: '${_ulasanList.length}',
                            onTap: () => setState(() => _akunView = 'ulasan'),
                          ),
                          _akunStatDivider(),
                          _akunStatItem(
                            label: 'QnA',
                            value: '${_pesanList.length}',
                            onTap: () => setState(() => _akunView = 'qna'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _borderSoft),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _akunMenuTile(
                        icon: Icons.person_outline,
                        title: 'Profil Saya',
                        subtitle: 'Lihat & ubah data diri serta password',
                        onTap: () => setState(() => _akunView = 'profil'),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(14),
                        ),
                      ),
                      const Divider(height: 1, color: _borderSoft),
                      _akunMenuTile(
                        icon: Icons.rate_review_outlined,
                        title: 'Ulasan Saya',
                        subtitle: 'Kelola ulasan hotel yang pernah kamu tulis',
                        count: _ulasanList.length,
                        onTap: () => setState(() => _akunView = 'ulasan'),
                      ),
                      const Divider(height: 1, color: _borderSoft),
                      _akunMenuTile(
                        icon: Icons.question_answer_outlined,
                        title: 'QnA Saya',
                        subtitle: 'Pantau pertanyaan & balasan seputar hotel',
                        count: _pesanList.length,
                        onTap: () => setState(() => _akunView = 'qna'),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _borderSoft),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: _akunMenuTile(
                    icon: Icons.logout,
                    iconColor: const Color(0xFFDC2626),
                    title: 'Keluar',
                    titleColor: const Color(0xFFDC2626),
                    subtitle: 'Keluar dari sesi akun saat ini',
                    showChevron: false,
                    onTap: _confirmLogout,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _akunStatDivider() {
    return Container(width: 1, height: 32, color: _borderSoft);
  }

  Widget _akunStatItem({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _brandTeal,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(fontSize: 12.5, color: _textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _akunMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
    int? count,
    bool showChevron = true,
    BorderRadius? borderRadius,
  }) {
    final effectiveIconColor = iconColor ?? _brandTeal;
    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: effectiveIconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: effectiveIconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: titleColor ?? _textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12.5, color: _textMuted),
                    ),
                  ],
                ),
              ),
              if (count != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _pageBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _borderSoft),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _brandTeal,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (showChevron)
                const Icon(Icons.chevron_right, color: _textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUlasanList() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _akunCenteredBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSubPageHeader('Ulasan Saya (${_ulasanList.length})'),
                if (_ulasanList.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _borderSoft),
                    ),
                    child: const Text(
                      'Belum ada ulasan yang kamu tulis.\nPilih hotel di tab Jelajah untuk memberi ulasan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _textMuted),
                    ),
                  )
                else
                  ..._ulasanList.map((r) {
                    final rating = _toInt(r['rating']);
                    final reviewId = _toInt(r['id']);
                    final hotelId = _toInt(r['hotel_id']);
                    final hotelStub = PenginapanModel(
                      id: hotelId,
                      namaPenginapan: (r['hotel_nama'] ?? 'Hotel').toString(),
                      alamat: '',
                    );

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _borderSoft),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (r['hotel_nama'] ?? 'Hotel').toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: _textDark,
                                    ),
                                  ),
                                ),
                                Row(
                                  children: List.generate(
                                    rating,
                                    (_) => const Icon(
                                      Icons.star_rounded,
                                      size: 16,
                                      color: Color(0xFFF59E0B),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit Ulasan',
                                  onPressed: () =>
                                      _openReviewDialog(hotelStub, existing: r),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus Ulasan',
                                  onPressed: () => _hapusUlasan(reviewId),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ],
                            ),
                            if ((r['judul'] ?? '').toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                r['judul'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text((r['isi'] ?? '').toString()),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQnaList() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _akunCenteredBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSubPageHeader('QnA Saya (${_pesanList.length})'),
                if (_pesanList.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _borderSoft),
                    ),
                    child: const Text(
                      'Belum ada pertanyaan yang diajukan.\nGunakan tombol Tanya pada kartu hotel.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _textMuted),
                    ),
                  )
                else
                  ..._pesanList.map((p) {
                    final jawabanList = p['jawaban_list'] is List
                        ? (p['jawaban_list'] as List)
                              .whereType<Map<String, dynamic>>()
                              .toList()
                        : <Map<String, dynamic>>[];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _borderSoft),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (p['hotel_nama'] ?? 'Hotel').toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: _textDark,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () => _editPertanyaan(p),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus',
                                  onPressed: () =>
                                      _hapusPertanyaan(_toInt(p['id'])),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Pertanyaan: ${(p['pesan'] ?? '').toString()}',
                            ),
                            const SizedBox(height: 8),
                            if (jawabanList.isEmpty)
                              const Text(
                                'Belum ada jawaban dari admin/pengunjung.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontStyle: FontStyle.italic,
                                  color: _textMuted,
                                ),
                              )
                            else
                              ...jawabanList.map(
                                (ans) => Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0FDF4),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFBBF7D0),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${ans['nama'] ?? 'Admin'} (${ans['role'] ?? 'admin'})',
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
                                          color: Color(0xFF15803D),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileFieldLabel(String text, {bool optional = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: _textDark,
          ),
          children: optional
              ? const [
                  TextSpan(
                    text: ' (opsional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      color: _textMuted,
                    ),
                  ),
                ]
              : [],
        ),
      ),
    );
  }

  InputDecoration _profileInputDecoration({String? hint, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _textMuted, fontSize: 14),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFD6D3D1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFD6D3D1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _brandTeal, width: 1.6),
      ),
    );
  }

  bool get _hasAnyPasswordInput =>
      _pwLamaController.text.isNotEmpty ||
      _pwBaruController.text.isNotEmpty ||
      _pwKonfController.text.isNotEmpty;

  Widget _buildProfileForm() {
    final namaDisplay = _namaController.text.trim().isNotEmpty
        ? _namaController.text.trim()
        : (widget.session.user?.name ?? 'Pengunjung');
    final emailDisplay = _emailController.text.trim().isNotEmpty
        ? _emailController.text.trim()
        : (widget.session.user?.email ?? '-');
    final initial = namaDisplay.isNotEmpty ? namaDisplay[0].toUpperCase() : 'P';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: _akunCenteredBody(
        child: Form(
          key: _profileFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSubPageHeader('Profil Saya'),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderSoft),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: _brandTeal,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Georgia',
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaDisplay,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            emailDisplay,
                            style: const TextStyle(
                              fontSize: 13,
                              color: _textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Edit Data Profil',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Perbarui informasi pribadi dan detail kontak Anda.',
                      style: TextStyle(fontSize: 13, color: _textMuted),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isTwoCol = constraints.maxWidth >= 560;
                        final namaField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _profileFieldLabel('Nama Lengkap'),
                            TextFormField(
                              controller: _namaController,
                              decoration: _profileInputDecoration(
                                hint: 'Masukkan nama lengkap',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length < 2)
                                  ? 'Nama minimal 2 karakter.'
                                  : null,
                            ),
                          ],
                        );
                        final emailField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _profileFieldLabel('Email'),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _profileInputDecoration(
                                hint: 'nama@email.com',
                              ),
                              validator: (v) => (v == null || !v.contains('@'))
                                  ? 'Format email tidak valid.'
                                  : null,
                            ),
                          ],
                        );
                        final noHpField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _profileFieldLabel('No. HP', optional: true),
                            TextFormField(
                              controller: _noHpController,
                              keyboardType: TextInputType.phone,
                              decoration: _profileInputDecoration(
                                hint: '08xxxxxxxxxx',
                              ),
                              validator: (v) {
                                final trimmed = (v ?? '').trim();
                                if (trimmed.isEmpty) return null;
                                final digits = trimmed.replaceAll(
                                  RegExp(r'[^0-9]'),
                                  '',
                                );
                                if (digits.length < 8 || digits.length > 15) {
                                  return 'No. HP harus 8–15 digit angka.';
                                }
                                return null;
                              },
                            ),
                          ],
                        );
                        final jkField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _profileFieldLabel('Jenis Kelamin', optional: true),
                            DropdownButtonFormField<String>(
                              key: ValueKey('jk_$_jenisKelamin'),
                              initialValue: _jenisKelamin,
                              decoration: _profileInputDecoration(),
                              items: const [
                                DropdownMenuItem(
                                  value: '',
                                  child: Text('— Pilih —'),
                                ),
                                DropdownMenuItem(
                                  value: 'Laki-laki',
                                  child: Text('Laki-laki'),
                                ),
                                DropdownMenuItem(
                                  value: 'Perempuan',
                                  child: Text('Perempuan'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _jenisKelamin = v ?? ''),
                            ),
                          ],
                        );
                        final tglLahirField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _profileFieldLabel('Tanggal Lahir', optional: true),
                            TextFormField(
                              key: ValueKey('tgl_${_tglLahirController.text}'),
                              initialValue: _formatTanggalIndo(
                                _tglLahirController.text,
                              ),
                              readOnly: true,
                              onTap: _pickTanggalLahir,
                              decoration: _profileInputDecoration(
                                hint: 'Pilih tanggal lahir',
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_tglLahirController.text.isNotEmpty)
                                      IconButton(
                                        tooltip: 'Hapus tanggal lahir',
                                        onPressed: () {
                                          setState(() {
                                            _tglLahirController.clear();
                                          });
                                        },
                                        icon: const Icon(Icons.clear, size: 18),
                                      ),
                                    IconButton(
                                      tooltip: 'Pilih tanggal',
                                      onPressed: _pickTanggalLahir,
                                      icon: const Icon(
                                        Icons.calendar_today,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                        final kotaField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _profileFieldLabel('Kota Asal', optional: true),
                            TextFormField(
                              controller: _kotaAsalController,
                              decoration: _profileInputDecoration(
                                hint: 'Contoh: Medan',
                              ),
                            ),
                          ],
                        );

                        if (!isTwoCol) {
                          return Column(
                            children: [
                              namaField,
                              const SizedBox(height: 14),
                              emailField,
                              const SizedBox(height: 14),
                              noHpField,
                              const SizedBox(height: 14),
                              jkField,
                              const SizedBox(height: 14),
                              tglLahirField,
                              const SizedBox(height: 14),
                              kotaField,
                            ],
                          );
                        }

                        return Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: namaField),
                                const SizedBox(width: 14),
                                Expanded(child: emailField),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: noHpField),
                                const SizedBox(width: 14),
                                Expanded(child: jkField),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: tglLahirField),
                                const SizedBox(width: 14),
                                Expanded(child: kotaField),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Keamanan & Ganti Password (opsional)',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Kosongkan jika tidak ingin mengubah password.',
                      style: TextStyle(fontSize: 13, color: _textMuted),
                    ),
                    const SizedBox(height: 18),
                    _profileFieldLabel('Password Terkini'),
                    TextFormField(
                      controller: _pwLamaController,
                      obscureText: _obscurePwLama ?? true,
                      decoration: _profileInputDecoration(
                        hint: 'Masukkan password terkini',
                        suffixIcon: IconButton(
                          tooltip: (_obscurePwLama ?? true)
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: () => setState(
                            () => _obscurePwLama = !(_obscurePwLama ?? true),
                          ),
                          icon: Icon(
                            (_obscurePwLama ?? true)
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 19,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (!_hasAnyPasswordInput) return null;
                        if (v == null || v.isEmpty) {
                          return 'Masukkan password terkini untuk mengganti password.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _profileFieldLabel('Password Baru'),
                    TextFormField(
                      controller: _pwBaruController,
                      obscureText: _obscurePwBaru ?? true,
                      decoration: _profileInputDecoration(
                        hint: 'Minimal 8 karakter, kombinasi huruf & angka',
                        suffixIcon: IconButton(
                          tooltip: (_obscurePwBaru ?? true)
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: () => setState(
                            () => _obscurePwBaru = !(_obscurePwBaru ?? true),
                          ),
                          icon: Icon(
                            (_obscurePwBaru ?? true)
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 19,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (!_hasAnyPasswordInput) return null;
                        final val = v ?? '';
                        if (val.length < 8) {
                          return 'Password baru minimal 8 karakter.';
                        }
                        if (!RegExp(r'[A-Za-z]').hasMatch(val) ||
                            !RegExp(r'[0-9]').hasMatch(val)) {
                          return 'Password baru harus mengandung huruf dan angka.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _profileFieldLabel('Konfirmasi Password Baru'),
                    TextFormField(
                      controller: _pwKonfController,
                      obscureText: _obscurePwKonf ?? true,
                      decoration: _profileInputDecoration(
                        hint: 'Ulangi password baru',
                        suffixIcon: IconButton(
                          tooltip: (_obscurePwKonf ?? true)
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: () => setState(
                            () => _obscurePwKonf = !(_obscurePwKonf ?? true),
                          ),
                          icon: Icon(
                            (_obscurePwKonf ?? true)
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 19,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (!_hasAnyPasswordInput) return null;
                        if (v != _pwBaruController.text) {
                          return 'Konfirmasi password tidak cocok.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _savingProfile ? null : _saveProfile,
                  style: FilledButton.styleFrom(
                    backgroundColor: _brandTeal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 15,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: _savingProfile
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _savingProfile ? 'Menyimpan...' : 'Simpan Perubahan Profil',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
