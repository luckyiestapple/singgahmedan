import 'package:material_ui/material_ui.dart';

import '../models/kuliner_model.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import 'penginapan_list_screen.dart';

typedef AdminRow = Map<String, dynamic>;

class AdminDashboardScreen extends StatefulWidget {
  final AuthSession session;
  final ApiService apiService;

  const AdminDashboardScreen({
    super.key,
    required this.session,
    required this.apiService,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const Color _sidebarBg = Color(0xFF0E4740);
  static const Color _sidebarActive = Color(0xFF1A6157);
  static const Color _accentGold = Color(0xFFD9A84E);
  static const Color _accentWarm = Color(0xFFB45309);
  static const Color _pageBg = Color(0xFFF6F3EC);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  static const List<({String id, String label, IconData icon})> _menus = [
    (id: 'ringkasan', label: 'Ringkasan', icon: Icons.dashboard_rounded),
    (id: 'hotel', label: 'Hotel', icon: Icons.hotel_rounded),
    (id: 'ulasan', label: 'Ulasan', icon: Icons.star_rounded),
    (id: 'qna', label: 'QnA', icon: Icons.question_answer_rounded),
    (id: 'pengguna', label: 'Pengguna', icon: Icons.people_alt_rounded),
    (
      id: 'kuliner',
      label: 'Integrasi Kuliner',
      icon: Icons.restaurant_rounded,
    ),
  ];

  String _activeMenu = 'ringkasan';
  bool _isLoading = true;
  bool _isSyncingKuliner = false;
  String? _errorMsg;

  // Statistik asli dari database CI4
  int _countHotel = 0;
  int _countGeo = 0;
  int _countPesan = 0;
  int _countPesanBaru = 0;
  int _countUlasan = 0;
  int _countPengguna = 0;
  int _countKuliner = 0;

  String _kulinerServerUrl = '';
  String _kulinerSyncTerakhir = 'belum pernah';

  List<AdminRow> _pesanList = [];
  List<AdminRow> _ulasanList = [];
  List<AdminRow> _penggunaList = [];
  List<KulinerModel> _kulinerList = [];

  final TextEditingController _qnaSearchController = TextEditingController();
  String _qnaSearchQuery = '';
  String _qnaStatusDraft = '';
  String _qnaStatusFilter = '';

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void dispose() {
    _qnaSearchController.dispose();
    super.dispose();
  }

  String _formatTanggalPendek(dynamic raw) {
    final text = (raw ?? '').toString().trim();
    if (text.isEmpty) return '-';
    final dt = DateTime.tryParse(text);
    if (dt == null) return text;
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

  Widget _buildRatingStars(int rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        rating,
        (_) =>
            const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
      ),
    );
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    try {
      final data = await widget.apiService.fetchAdminDashboard();
      if (!mounted) return;

      final counts = data['counts'] is Map<String, dynamic>
          ? data['counts'] as Map<String, dynamic>
          : <String, dynamic>{};
      final kInfo = data['kuliner_info'] is Map<String, dynamic>
          ? data['kuliner_info'] as Map<String, dynamic>
          : <String, dynamic>{};

      final rawPesan = (data['pesan'] as List?) ?? [];
      final rawUlasan = (data['ulasan'] as List?) ?? [];
      final rawPengguna = (data['pengguna'] as List?) ?? [];
      final rawKuliner = (data['kuliner'] as List?) ?? [];

      setState(() {
        _countHotel = _toInt(counts['hotel']);
        _countGeo = _toInt(counts['geo']);
        _countPesan = _toInt(counts['pesan']);
        _countPesanBaru = _toInt(counts['pesanBaru']);
        _countUlasan = _toInt(counts['ulasan']);
        _countPengguna = _toInt(counts['pengguna']);
        _countKuliner = _toInt(counts['kuliner']);

        _kulinerServerUrl = (kInfo['api_url'] ?? '').toString();
        final syncRaw = kInfo['sync_terakhir']?.toString();
        _kulinerSyncTerakhir = (syncRaw != null && syncRaw.isNotEmpty)
            ? syncRaw
            : 'belum pernah';

        _pesanList = rawPesan.whereType<AdminRow>().toList();
        _ulasanList = rawUlasan.whereType<AdminRow>().toList();
        _penggunaList = rawPengguna.whereType<AdminRow>().toList();
        _kulinerList = rawKuliner
            .whereType<AdminRow>()
            .map(KulinerModel.fromJson)
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMsg = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sinkronKuliner() async {
    setState(() => _isSyncingKuliner = true);
    try {
      final msg = await widget.apiService.sinkronAdminKuliner();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: _brandTeal));
      await _loadDashboardData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sinkronisasi gagal: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSyncingKuliner = false);
      }
    }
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

  void _bukaTautanDialog(String judul, String path) {
    final baseSite = widget.session.baseUrl.replaceAll('/api/v1', '');
    final url = '$baseSite$path';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judul),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tautan halaman Web Singgah Medan:'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _pageBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _borderSoft),
              ),
              child: SelectableText(
                url,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _brandTeal,
                ),
              ),
            ),
          ],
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

  void _selectMenu(String id, {bool closeDrawer = false}) {
    if (closeDrawer) Navigator.of(context).pop();
    if (id == 'hotel') {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => PenginapanListScreen(
                session: widget.session,
                apiService: widget.apiService,
              ),
            ),
          )
          .then((_) => _loadDashboardData());
      return;
    }
    setState(() => _activeMenu = id);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 860;

    Widget buildSidebar({bool inDrawer = false}) {
      return Container(
        width: 256,
        color: _sidebarBg,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Brand header dengan latar ivory lembut agar logo transparan tampil bersih
              Container(
                margin: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _pageBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Image.asset('logo.png', height: 56, fit: BoxFit.contain),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _brandTeal.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'PANEL ADMIN',
                        style: TextStyle(
                          color: _brandTeal,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: _menus.map((m) {
                    final isOn = _activeMenu == m.id;
                    final showQnaBadge = m.id == 'qna' && _countPesanBaru > 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Material(
                        color: isOn ? _sidebarActive : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _selectMenu(m.id, closeDrawer: inDrawer),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  m.icon,
                                  size: 19,
                                  color: isOn
                                      ? _accentGold
                                      : const Color(0xFFA7C4BF),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    m.label,
                                    style: TextStyle(
                                      color: isOn
                                          ? Colors.white
                                          : const Color(0xFFD1DFDC),
                                      fontWeight: isOn
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                if (showQnaBadge)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _accentGold,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$_countPesanBaru',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1C1917),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Divider(color: Color(0xFF235C54), height: 1),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _bukaTautanDialog('Lihat Situs Publik', '/'),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.open_in_new_rounded,
                              size: 17,
                              color: Color(0xFFB8CCC8),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Lihat Situs Publik',
                              style: TextStyle(
                                color: Color(0xFFD1DFDC),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _confirmLogout,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              size: 17,
                              color: Color(0xFFFCA5A5),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Keluar',
                              style: TextStyle(
                                color: Color(0xFFFCA5A5),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: isWide
          ? null
          : AppBar(
              backgroundColor: _pageBg,
              foregroundColor: _brandTeal,
              elevation: 0,
              scrolledUnderElevation: 1,
              surfaceTintColor: _pageBg,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: _borderSoft),
              ),
              title: Row(
                children: [
                  Image.asset('logo.png', height: 34, fit: BoxFit.contain),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _brandTeal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Admin',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _brandTeal,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: _loadDashboardData,
                  icon: const Icon(Icons.refresh_rounded),
                ),
                IconButton(
                  tooltip: 'Keluar',
                  onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout_rounded),
                ),
              ],
            ),
      drawer: isWide ? null : Drawer(child: buildSidebar(inDrawer: true)),
      body: Row(
        children: [
          if (isWide) buildSidebar(),
          Expanded(
            child: RefreshIndicator(
              color: _brandTeal,
              onRefresh: _loadDashboardData,
              child: _buildActiveSection(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSection() {
    return switch (_activeMenu) {
      'qna' => _buildQnaSection(),
      'ulasan' => _buildUlasanSection(),
      'pengguna' => _buildPenggunaSection(),
      'kuliner' => _buildKulinerSection(),
      _ => _buildRingkasanSection(),
    };
  }

  // ===========================================================================
  // 1. RINGKASAN (183 Hotel, 6 Pesan baru, 13 Ulasan, 13 Pengguna, 80 Kuliner)
  // ===========================================================================
  Widget _buildRingkasanSection() {
    final adminName = widget.session.user?.name ?? 'Administrator';

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      children: [
        // Welcome Hero Banner Admin
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_sidebarBg, _brandTeal, Color(0xFF1B6B60)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _sidebarBg.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DASHBOARD ADMINISTRATOR',
                          style: TextStyle(
                            color: _accentGold,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Halo, $adminName',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Kelola data penginapan, ulasan pengunjung, QnA, pengguna, dan integrasi kuliner Medan.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang data',
                    onPressed: _loadDashboardData,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => _selectMenu('hotel'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _accentGold,
                      foregroundColor: const Color(0xFF1C1917),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.hotel_rounded, size: 17),
                    label: const Text(
                      'Kelola Hotel',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isSyncingKuliner ? null : _sinkronKuliner,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isSyncingKuliner
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.sync_rounded, size: 17),
                    label: Text(
                      _isSyncingKuliner ? 'Menyinkron...' : 'Sinkron Kuliner',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _bukaTautanDialog(
                      'Cetak Laporan Rekap Hotel',
                      '/admin/laporan/hotel',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.print_outlined, size: 17),
                    label: const Text(
                      'Cetak Laporan',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator(color: _brandTeal)),
          )
        else ...[
          if (_errorMsg != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _whitePanel(
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: Color(0xFFDC2626)),
                ),
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final crossAxisCount = w >= 760
                  ? 3
                  : w >= 460
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: w >= 760 ? 2.1 : 2.35,
                children: [
                  _StatCard(
                    value: '$_countHotel',
                    title: 'Total Hotel',
                    subtitle: '$_countGeo sudah punya koordinat',
                    icon: Icons.hotel_rounded,
                    accentColor: _brandTeal,
                    onTap: () => _selectMenu('hotel'),
                  ),
                  _StatCard(
                    value: '$_countPesanBaru',
                    title: 'QnA Belum Dijawab',
                    subtitle: 'dari $_countPesan pertanyaan',
                    icon: Icons.question_answer_rounded,
                    accentColor: const Color(0xFFD97706),
                    onTap: () => _selectMenu('qna'),
                  ),
                  _StatCard(
                    value: '$_countUlasan',
                    title: 'Ulasan Pengunjung',
                    subtitle: 'moderasi ulasan hotel',
                    icon: Icons.star_rounded,
                    accentColor: _accentGold,
                    onTap: () => _selectMenu('ulasan'),
                  ),
                  _StatCard(
                    value: '$_countPengguna',
                    title: 'Pengguna Terdaftar',
                    subtitle: 'kelola akun & peran',
                    icon: Icons.people_alt_rounded,
                    accentColor: const Color(0xFF0284C7),
                    onTap: () => _selectMenu('pengguna'),
                  ),
                  _StatCard(
                    value: '$_countKuliner',
                    title: 'Data Kuliner',
                    subtitle: 'sinkron: $_kulinerSyncTerakhir',
                    icon: Icons.restaurant_rounded,
                    accentColor: _accentWarm,
                    onTap: () => _selectMenu('kuliner'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          _whitePanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Ulasan terkini',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Georgia',
                        color: _textDark,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _selectMenu('ulasan'),
                      style: TextButton.styleFrom(foregroundColor: _sidebarBg),
                      child: const Text(
                        'Lihat semua ulasan →',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 720),
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        const Color(0xFFFAF8F3),
                      ),
                      columns: const [
                        DataColumn(
                          label: Text(
                            'TANGGAL',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textMuted,
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'PENGULAS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textMuted,
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'HOTEL',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textMuted,
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'RATING',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textMuted,
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'ULASAN',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textMuted,
                            ),
                          ),
                        ),
                      ],
                      rows: _ulasanList.isEmpty
                          ? const [
                              DataRow(
                                cells: [
                                  DataCell(
                                    Text(
                                      'Belum ada ulasan.',
                                      style: TextStyle(color: _textMuted),
                                    ),
                                  ),
                                  DataCell(Text('—')),
                                  DataCell(Text('—')),
                                  DataCell(Text('—')),
                                  DataCell(Text('—')),
                                ],
                              ),
                            ]
                          : _ulasanList.take(10).map((r) {
                              final rating = _toInt(r['rating']).clamp(1, 5);
                              final pengulas =
                                  (r['penulis'] ?? r['nama'] ?? 'Anonymous')
                                      .toString();
                              final hotel = (r['hotel_nama'] ?? '-').toString();
                              final ulasan = (r['isi'] ?? r['komentar'] ?? '-')
                                  .toString();
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(_formatTanggalPendek(r['created_at'])),
                                  ),
                                  DataCell(
                                    Text(
                                      pengulas,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: _textDark,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      hotel,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _sidebarBg,
                                      ),
                                    ),
                                  ),
                                  DataCell(_buildRatingStars(rating)),
                                  DataCell(
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 260,
                                      ),
                                      child: Text(
                                        ulasan,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // 2. QnA (identik dengan Web CI4 localhost:8080/admin/qna)
  // ===========================================================================
  String _qnaPenanyaName(AdminRow p) {
    final nama = (p['nama'] ?? '').toString().trim();
    return nama.isEmpty ? 'Anonymous' : nama;
  }

  bool _isQnaAnswered(AdminRow p) {
    final balasan = (p['balasan_admin'] ?? '').toString().trim();
    final status = (p['status'] ?? '').toString().toLowerCase().trim();
    return balasan.isNotEmpty || status == 'selesai';
  }

  Widget _qnaStatusBadge(bool answered) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: answered ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        answered ? 'Sudah Dijawab' : 'Belum Dijawab',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: answered ? const Color(0xFF166534) : const Color(0xFF92400E),
        ),
      ),
    );
  }

  void _applyQnaFilter() {
    setState(() {
      _qnaSearchQuery = _qnaSearchController.text.trim().toLowerCase();
      _qnaStatusFilter = _qnaStatusDraft;
    });
  }

  Future<void> _confirmDeleteQna(AdminRow p) async {
    final id = _toInt(p['id']);
    final penanya = _qnaPenanyaName(p);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pertanyaan'),
        content: Text(
          'Yakin ingin menghapus pertanyaan dari "$penanya"? Tindakan ini tidak dapat dibatalkan.',
        ),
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
      final msg = await widget.apiService.deleteAdminPesan(id);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: _brandTeal),
      );
      await _loadDashboardData();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus pertanyaan: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  Widget _buildQnaSection() {
    final filtered = _pesanList.where((p) {
      final answered = _isQnaAnswered(p);
      if (_qnaStatusFilter == 'baru' && answered) return false;
      if (_qnaStatusFilter == 'selesai' && !answered) return false;

      if (_qnaSearchQuery.isNotEmpty) {
        final pertanyaan = (p['pesan'] ?? '').toString().toLowerCase();
        final hotel = (p['hotel_nama'] ?? '').toString().toLowerCase();
        final penanya = _qnaPenanyaName(p).toLowerCase();
        if (!pertanyaan.contains(_qnaSearchQuery) &&
            !hotel.contains(_qnaSearchQuery) &&
            !penanya.contains(_qnaSearchQuery)) {
          return false;
        }
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      children: [
        const Text(
          'Pertanyaan & Jawaban (QnA) Terkini',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
            color: _textDark,
          ),
        ),
        const SizedBox(height: 18),
        _whitePanel(
          padding: const EdgeInsets.all(18),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 680;
              final searchField = TextField(
                controller: _qnaSearchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _applyQnaFilter(),
                decoration: InputDecoration(
                  labelText: 'Cari pertanyaan / hotel / penanya',
                  hintText: 'Kata kunci...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  isDense: true,
                ),
              );
              final statusDropdown = DropdownButtonFormField<String>(
                initialValue: _qnaStatusDraft,
                decoration: InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: '', child: Text('Semua')),
                  DropdownMenuItem(value: 'baru', child: Text('Belum Dijawab')),
                  DropdownMenuItem(
                    value: 'selesai',
                    child: Text('Sudah Dijawab'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _qnaStatusDraft = val);
                  }
                },
              );
              final applyButton = FilledButton(
                onPressed: _applyQnaFilter,
                style: FilledButton.styleFrom(
                  backgroundColor: _sidebarBg,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 15,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Terapkan',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    const SizedBox(height: 12),
                    statusDropdown,
                    const SizedBox(height: 12),
                    applyButton,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 3, child: searchField),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: statusDropdown),
                  const SizedBox(width: 12),
                  applyButton,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Menampilkan ${filtered.length} dari ${_pesanList.length} pertanyaan (diurutkan dari yang terbaru).',
          style: const TextStyle(fontSize: 13, color: _textMuted),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          _whitePanel(
            child: const Text(
              'Tidak ada pertanyaan QnA yang sesuai filter.',
              style: TextStyle(color: _textMuted),
            ),
          )
        else
          ...filtered.map((p) => _buildQnaCard(p)),
      ],
    );
  }

  Widget _buildQnaCard(AdminRow p) {
    final replyCtrl = TextEditingController(
      text: (p['balasan_admin'] ?? '').toString(),
    );
    final penanya = _qnaPenanyaName(p);
    final hotel = (p['hotel_nama'] ?? '-').toString();
    final tanggal = (p['created_at'] ?? '-').toString();
    final pertanyaan = (p['pesan'] ?? '(tanpa pertanyaan)').toString();
    final existingReply = (p['balasan_admin'] ?? '').toString().trim();
    final answered = _isQnaAnswered(p);
    bool isSending = false;

    return StatefulBuilder(
      builder: (context, setCardState) {
        Future<void> submitReply() async {
          final text = replyCtrl.text.trim();
          if (text.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Jawaban admin tidak boleh kosong.'),
                backgroundColor: Color(0xFFDC2626),
              ),
            );
            return;
          }
          setCardState(() => isSending = true);
          final messenger = ScaffoldMessenger.of(context);
          try {
            final msg = await widget.apiService.updateAdminPesan(
              id: _toInt(p['id']),
              status: 'selesai',
              balasanAdmin: text,
            );
            if (!mounted) return;
            messenger.showSnackBar(
              SnackBar(content: Text(msg), backgroundColor: _brandTeal),
            );
            await _loadDashboardData();
          } catch (e) {
            if (!mounted) return;
            messenger.showSnackBar(
              SnackBar(
                content: Text('Gagal mengirim jawaban: $e'),
                backgroundColor: const Color(0xFFDC2626),
              ),
            );
          } finally {
            if (mounted) {
              setCardState(() => isSending = false);
            }
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _whitePanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            penanya,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              color: _textDark,
                            ),
                          ),
                          _qnaStatusBadge(answered),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _confirmDeleteQna(p),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                      ),
                      child: const Text(
                        'Hapus',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(fontSize: 13, color: _textMuted),
                    children: [
                      const TextSpan(text: 'di '),
                      TextSpan(
                        text: hotel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _sidebarBg,
                        ),
                      ),
                      TextSpan(text: ' · $tanggal'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontSize: 14,
                      color: _textDark,
                      height: 1.45,
                    ),
                    children: [
                      const TextSpan(
                        text: 'Pertanyaan: ',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: pertanyaan),
                    ],
                  ),
                ),
                if (existingReply.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Jawaban Admin:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF166534),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          existingReply,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: _textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: replyCtrl,
                        decoration: InputDecoration(
                          hintText:
                              'Tulis jawaban admin untuk pertanyaan ini...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: isSending ? null : submitReply,
                      style: FilledButton.styleFrom(
                        backgroundColor: _sidebarBg,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: isSending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Kirim Jawaban',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // 3. ULASAN (persis admin/ulasan.php)
  // ===========================================================================
  Widget _buildUlasanSection() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      children: [
        const Text(
          'Ulasan pengunjung',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
            color: _textDark,
          ),
        ),
        const SizedBox(height: 16),
        if (_ulasanList.isEmpty)
          _whitePanel(
            child: const Text(
              'Belum ada ulasan.',
              style: TextStyle(color: _textMuted),
            ),
          )
        else
          ..._ulasanList.map((r) {
            final rating = _toInt(r['rating']).clamp(1, 5);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _whitePanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${r['penulis']}  ${'★' * rating}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final msg = await widget.apiService
                                .deleteAdminUlasan(_toInt(r['id']));
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(msg),
                                backgroundColor: _brandTeal,
                              ),
                            );
                            await _loadDashboardData();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                          ),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                    Text(
                      'di ${r['hotel_nama']} · ${r['created_at']}',
                      style: const TextStyle(fontSize: 12.5, color: _textMuted),
                    ),
                    const SizedBox(height: 8),
                    Text((r['isi'] ?? '').toString()),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // ===========================================================================
  // 4. PENGGUNA (persis admin/pengguna.php)
  // ===========================================================================
  Widget _buildPenggunaSection() {
    final myId = widget.session.user?.id ?? 0;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      children: [
        const Text(
          'Pengguna',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
            color: _textDark,
          ),
        ),
        const SizedBox(height: 16),
        _whitePanel(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 720),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFFAF8F3),
                ),
                columns: const [
                  DataColumn(
                    label: Text(
                      'NAMA',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'EMAIL',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'PERAN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'DAFTAR',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                  DataColumn(label: Text('')),
                ],
                rows: _penggunaList.map((u) {
                  final uid = _toInt(u['id']);
                  final isMe = uid == myId;
                  final isAdmin = u['role'] == 'admin';
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          (u['nama'] ?? '-').toString(),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(Text((u['email'] ?? '-').toString())),
                      DataCell(_statusChip((u['role'] ?? 'user').toString())),
                      DataCell(Text((u['created_at'] ?? '-').toString())),
                      DataCell(
                        isMe
                            ? const Text(
                                '(kamu)',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: _textMuted,
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    onPressed: () async {
                                      final msg = await widget.apiService
                                          .toggleAdminPenggunaPeran(uid);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(msg),
                                              backgroundColor: _brandTeal,
                                            ),
                                          );
                                      await _loadDashboardData();
                                    },
                                    child: Text(
                                      isAdmin
                                          ? 'Jadikan user'
                                          : 'Jadikan admin',
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      final msg = await widget.apiService
                                          .deleteAdminPengguna(uid);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(msg),
                                              backgroundColor: _brandTeal,
                                            ),
                                          );
                                      await _loadDashboardData();
                                    },
                                    style: TextButton.styleFrom(
                                      foregroundColor: const Color(0xFFDC2626),
                                    ),
                                    child: const Text('Hapus'),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 5. INTEGRASI KULINER (persis admin/kuliner.php — 80 tempat + 4 kolom)
  // ===========================================================================
  Widget _buildKulinerSection() {
    final serverDisplay = _kulinerServerUrl.isNotEmpty
        ? _kulinerServerUrl
        : '${widget.session.baseUrl}/kuliner';

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      children: [
        const Text(
          'Integrasi kuliner',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
            color: _textDark,
          ),
        ),
        const SizedBox(height: 16),
        _whitePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  const Text(
                    'Server kelompok kuliner:',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  SelectableText(
                    serverDisplay,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      color: _textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Data tersimpan: $_countKuliner tempat · sinkron terakhir: $_kulinerSyncTerakhir',
                style: const TextStyle(color: _textDark),
              ),
              const SizedBox(height: 18),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _isSyncingKuliner ? null : _sinkronKuliner,
                    style: FilledButton.styleFrom(
                      backgroundColor: _brandTeal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      _isSyncingKuliner
                          ? 'Menyinkronkan...'
                          : 'Sinkron sekarang',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Text(
                    'atau lewat terminal: php spark kuliner:sinkron',
                    style: TextStyle(fontSize: 13, color: _textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const Text(
          'Terakhir masuk',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
            color: _textDark,
          ),
        ),
        const SizedBox(height: 12),
        _whitePanel(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 740),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFFAF8F3),
                ),
                columns: const [
                  DataColumn(
                    label: Text(
                      'NAMA',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'KATEGORI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'KECAMATAN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'RATING',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                ],
                rows: _kulinerList.isEmpty
                    ? const [
                        DataRow(
                          cells: [
                            DataCell(
                              Text(
                                'Belum ada data.',
                                style: TextStyle(color: _textMuted),
                              ),
                            ),
                            DataCell(Text('-')),
                            DataCell(Text('-')),
                            DataCell(Text('-')),
                          ],
                        ),
                      ]
                    : _kulinerList.map((k) {
                        return DataRow(
                          cells: [
                            DataCell(
                              Text(
                                k.namaKuliner,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            DataCell(Text(k.kategori)),
                            DataCell(Text(k.kecamatan)),
                            DataCell(
                              Text(
                                k.rating != null
                                    ? k.rating!.toStringAsFixed(1)
                                    : '-',
                              ),
                            ),
                          ],
                        );
                      }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _whitePanel({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(20),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _statusChip(String status) {
    final s = status.toLowerCase();
    final (bg, fg) = switch (s) {
      'tersedia' ||
      'selesai' ||
      'admin' => (const Color(0xFFDCFCE7), const Color(0xFF166534)),
      'diproses' ||
      'penuh' ||
      'baru' => (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
      _ => (const Color(0xFFE0F2FE), const Color(0xFF075985)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _StatCard({
    required this.value,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6E1D6)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF14534B),
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF182421),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: Color(0xFF9CA3AF),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
