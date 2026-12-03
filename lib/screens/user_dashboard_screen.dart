import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/api_exception.dart';
import '../models/kuliner_model.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import '../utils/formatters.dart';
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
  static const Color _pageBg = Color(0xFFF4F1EA);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  int _tabIndex = 0;
  bool _isLoading = true;
  String? _errorMsg;

  // Jelajah & Filter Penginapan
  final TextEditingController _searchController = TextEditingController();
  List<PenginapanModel> _hotels = [];
  List<String> _kecamatanList = [];
  String _selectedKecamatan = '';
  String _selectedSarapan = '';
  String _selectedSort = 'rating';
  bool _loadingHotels = false;

  // Kuliner
  final TextEditingController _kulinerSearchController = TextEditingController();
  List<KulinerModel> _kulinerList = [];

  // Peta
  PenginapanModel? _selectedMapHotel;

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
    final base = widget.session.baseUrl.replaceFirst(RegExp(r'/api(/v1)?$'), '');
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
          sort: _selectedSort,
        ),
        widget.apiService.fetchKecamatan().catchError((_) => <String>[]),
        widget.apiService.fetchKuliner().catchError((_) => <KulinerModel>[]),
        widget.apiService
            .fetchNotifikasi()
            .catchError((_) => <String, dynamic>{}),
      ]);

      final dash = results[0] as Map<String, dynamic>;
      final hotels = results[1] as List<PenginapanModel>;
      final kecList = results[2] as List<String>;
      final kulList = results[3] as List<KulinerModel>;
      final notifData = results[4] as Map<String, dynamic>;

      final userMap = dash['user'] is Map<String, dynamic>
          ? dash['user'] as Map<String, dynamic>
          : <String, dynamic>{};

      final favIdsRaw = dash['favorite_ids'] is List
          ? dash['favorite_ids'] as List
          : const [];
      final favRaw = dash['favorit'] is List ? dash['favorit'] as List : const [];
      final ulasanRaw =
          dash['ulasan'] is List ? dash['ulasan'] as List : const [];
      final pesanRaw = dash['pesan'] is List ? dash['pesan'] as List : const [];
      final notifRaw =
          notifData['items'] is List ? notifData['items'] as List : const [];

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
        final jk = (userMap['jenis_kelamin'] ?? '').toString();
        _jenisKelamin = (jk == 'Laki-laki' || jk == 'Perempuan') ? jk : '';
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
      final list = await widget.apiService.fetchPenginapan(
        search: _searchController.text.trim(),
        kecamatan: _selectedKecamatan,
        sarapan: _selectedSarapan,
        sort: _selectedSort,
      );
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

  Future<void> _openReviewDialog(
    PenginapanModel hotel, {
    Map<String, dynamic>? existing,
  }) async {
    int rating = existing != null ? _toInt(existing['rating']).clamp(1, 5) : 5;
    final judulCtrl =
        TextEditingController(text: (existing?['judul'] ?? '').toString());
    final isiCtrl =
        TextEditingController(text: (existing?['isi'] ?? '').toString());
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Ulas ${hotel.namaPenginapan}'
                : 'Edit Ulasan',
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
    final initial = DateTime.tryParse(_tglLahirController.text.trim()) ??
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
      _tglLahirController.text = '${picked.year}-$mm-$dd';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;

    return Scaffold(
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
            onPressed: widget.apiService.logout,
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
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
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
    );
  }

  Widget _buildJelajahTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _searchHotels(),
            decoration: InputDecoration(
              hintText: 'Cari penginapan atau kecamatan di Medan...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: _searchHotels,
                icon: const Icon(Icons.arrow_forward),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _borderSoft),
              ),
              isDense: true,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              DropdownButton<String>(
                value: _selectedKecamatan,
                hint: const Text('Kecamatan'),
                underline: const SizedBox.shrink(),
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
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Sarapan Gratis'),
                selected: _selectedSarapan == 'ya',
                onSelected: (sel) {
                  setState(() => _selectedSarapan = sel ? 'ya' : '');
                  _searchHotels();
                },
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _selectedSort,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'rating', child: Text('Rating Tertinggi')),
                  DropdownMenuItem(value: 'ulasan', child: Text('Ulasan Terbanyak')),
                  DropdownMenuItem(value: 'nama', child: Text('Nama A-Z')),
                ],
                onChanged: (v) {
                  setState(() => _selectedSort = v ?? 'rating');
                  _searchHotels();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingHotels
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  child: _hotels.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            Center(
                              child: Text(
                                'Belum ada data penginapan ditemukan.',
                                style: TextStyle(color: _textMuted),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                          itemCount: _hotels.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) => _buildHotelCard(_hotels[i]),
                        ),
                ),
        ),
      ],
    );
  }

  Widget _buildKulinerTab() {
    final query = _kulinerSearchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _kulinerList
        : _kulinerList.where((k) {
            return k.namaKuliner.toLowerCase().contains(query) ||
                k.kategori.toLowerCase().contains(query) ||
                k.alamat.toLowerCase().contains(query);
          }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _kulinerSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari kuliner khas Medan atau kategori...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _borderSoft),
              ),
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadAll,
            child: filtered.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Center(
                        child: Text(
                          'Belum ada data kuliner ditemukan.',
                          style: TextStyle(color: _textMuted),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final k = filtered[i];
                      return Container(
                        padding: const EdgeInsets.all(14),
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
                                    k.namaKuliner,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15.5,
                                      color: _textDark,
                                    ),
                                  ),
                                ),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(k.kategori),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              k.alamat,
                              style: const TextStyle(
                                fontSize: 13,
                                color: _textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Jam buka: ${k.jamBuka}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                Text(
                                  formatRupiah(k.hargaRataRata),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _brandTeal,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPetaTab() {
    final mapped = _hotels
        .where((h) => h.latitude != null && h.longitude != null)
        .toList();

    if (mapped.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada penginapan dengan koordinat peta.',
          style: TextStyle(color: _textMuted),
        ),
      );
    }

    double minLat = mapped.first.latitude!;
    double maxLat = mapped.first.latitude!;
    double minLng = mapped.first.longitude!;
    double maxLng = mapped.first.longitude!;
    for (final h in mapped) {
      minLat = math.min(minLat, h.latitude!);
      maxLat = math.max(maxLat, h.latitude!);
      minLng = math.min(minLng, h.longitude!);
      maxLng = math.max(maxLng, h.longitude!);
    }
    final latSpan = math.max(0.01, maxLat - minLat);
    final lngSpan = math.max(0.01, maxLng - minLng);

    final selected = _selectedMapHotel ?? mapped.first;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F2EF),
                  border: Border.all(color: _borderSoft),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    const pad = 28.0;
                    return InteractiveViewer(
                      minScale: 1,
                      maxScale: 3.5,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: Size(w, h),
                            painter: _MedanGridPainter(),
                          ),
                          ...mapped.map((hotel) {
                            final nx = (hotel.longitude! - minLng) / lngSpan;
                            final ny = 1 - ((hotel.latitude! - minLat) / latSpan);
                            final left = pad + nx * (w - pad * 2) - 16;
                            final top = pad + ny * (h - pad * 2) - 16;
                            final isSel = hotel.id == selected.id;
                            return Positioned(
                              left: left,
                              top: top,
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedMapHotel = hotel),
                                child: Tooltip(
                                  message: hotel.namaPenginapan,
                                  child: Icon(
                                    Icons.location_on,
                                    size: isSel ? 34 : 26,
                                    color: isSel
                                        ? const Color(0xFFE11D48)
                                        : _brandTeal,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _borderSoft),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.namaPenginapan,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${selected.kecamatan} • ${selected.latitude!.toStringAsFixed(4)}, ${selected.longitude!.toStringAsFixed(4)}',
                      style: const TextStyle(fontSize: 12.5, color: _textMuted),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () => _openDetail(selected),
                style: FilledButton.styleFrom(backgroundColor: _brandTeal),
                child: const Text('Buka Detail'),
              ),
            ],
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
                const Icon(
                  Icons.favorite_border,
                  size: 56,
                  color: _textMuted,
                ),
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

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderSoft),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openDetail(hotel),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (fotoUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        fotoUrl,
                        width: 74,
                        height: 74,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 74,
                          height: 74,
                          color: _pageBg,
                          child: const Icon(Icons.hotel_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hotel.namaPenginapan,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hotel.alamat,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isFav ? 'Hapus dari favorit' : 'Simpan favorit',
                    onPressed: () => _toggleFavorit(hotel),
                    icon: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? const Color(0xFFE11D48) : _textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: _brandTeal,
                    ),
                    label: Text(hotel.kecamatan),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('Sarapan: ${hotel.sarapan}'),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _openReviewDialog(hotel),
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: const Text('Beri Ulasan'),
                  ),
                  TextButton.icon(
                    onPressed: () => _openTanyaDialog(hotel),
                    icon: const Icon(Icons.question_answer_outlined, size: 18),
                    label: const Text('Tanya'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _openDetail(hotel),
                    child: const Text('Detail'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAkunTab() {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              labelColor: _brandTeal,
              indicatorColor: _brandTeal,
              tabs: [
                const Tab(text: 'Profil'),
                Tab(text: 'Ulasan (${_ulasanList.length})'),
                Tab(text: 'QnA (${_pesanList.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildProfileForm(),
                _buildUlasanList(),
                _buildQnaList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUlasanList() {
    if (_ulasanList.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada ulasan yang kamu tulis.\nPilih hotel di tab Jelajah untuk memberi ulasan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _textMuted),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _ulasanList.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final r = _ulasanList[i];
          final rating = _toInt(r['rating']);
          final reviewId = _toInt(r['id']);
          final hotelId = _toInt(r['hotel_id']);
          final hotelStub = PenginapanModel(
            id: hotelId,
            namaPenginapan: (r['hotel_nama'] ?? 'Hotel').toString(),
            alamat: '',
          );

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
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
                      icon: const Icon(Icons.edit_outlined, size: 18),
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
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
                const SizedBox(height: 4),
                Text((r['isi'] ?? '').toString()),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQnaList() {
    if (_pesanList.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada pertanyaan yang diajukan.\nGunakan tombol Tanya pada kartu hotel.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _textMuted),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _pesanList.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final p = _pesanList[i];
          final jawabanList = p['jawaban_list'] is List
              ? (p['jawaban_list'] as List)
                    .whereType<Map<String, dynamic>>()
                    .toList()
              : <Map<String, dynamic>>[];

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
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
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      onPressed: () => _hapusPertanyaan(_toInt(p['id'])),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
                Text('Pertanyaan: ${(p['pesan'] ?? '').toString()}'),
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
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                            style: const TextStyle(color: Color(0xFF15803D)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _borderSoft),
        ),
        child: Form(
          key: _profileFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit Data Profil',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Selaras dengan halaman /akun di Web Singgah Medan.',
                style: TextStyle(fontSize: 13, color: _textMuted),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'Nama minimal 2 karakter.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Format email tidak valid.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noHpController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. HP (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _jenisKelamin,
                decoration: const InputDecoration(
                  labelText: 'Jenis Kelamin (opsional)',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: '', child: Text('— Pilih —')),
                  DropdownMenuItem(
                    value: 'Laki-laki',
                    child: Text('Laki-laki'),
                  ),
                  DropdownMenuItem(
                    value: 'Perempuan',
                    child: Text('Perempuan'),
                  ),
                ],
                onChanged: (v) => setState(() => _jenisKelamin = v ?? ''),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tglLahirController,
                readOnly: true,
                onTap: _pickTanggalLahir,
                decoration: InputDecoration(
                  labelText: 'Tanggal Lahir (opsional)',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: _pickTanggalLahir,
                    icon: const Icon(Icons.calendar_today),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kotaAsalController,
                decoration: const InputDecoration(
                  labelText: 'Kota Asal (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const Divider(height: 28),
              const Text(
                'Ganti Password (opsional)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _pwLamaController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password Terkini',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _pwBaruController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password Baru (min. 8 karakter, huruf & angka)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _pwKonfController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Konfirmasi Password Baru',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _savingProfile ? null : _saveProfile,
                style: FilledButton.styleFrom(
                  backgroundColor: _brandTeal,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _savingProfile
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan Perubahan Profil'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedanGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD0E1DC)
      ..strokeWidth = 1;
    const step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
