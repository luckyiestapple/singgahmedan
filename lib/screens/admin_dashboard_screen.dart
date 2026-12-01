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
  static const Color _sidebarBg = Color(0xFF133C36);
  static const Color _sidebarActive = Color(0xFF1B5E54);
  static const Color _pageBg = Color(0xFFF4F1EA);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  static const List<({String id, String label})> _menus = [
    (id: 'ringkasan', label: 'Ringkasan'),
    (id: 'hotel', label: 'Hotel'),
    (id: 'pesan', label: 'Pesan masuk'),
    (id: 'ulasan', label: 'Ulasan'),
    (id: 'pengguna', label: 'Pengguna'),
    (id: 'kuliner', label: 'Integrasi kuliner'),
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

  String _pesanStatusFilter = '';

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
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
        width: 240,
        color: _sidebarBg,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F6E63),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'S',
                        style: TextStyle(
                          color: Color(0xFFD97706),
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Admin',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Georgia',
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
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Material(
                        color: isOn ? _sidebarActive : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _selectMenu(m.id, closeDrawer: inDrawer),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Text(
                              m.label,
                              style: TextStyle(
                                color: isOn
                                    ? Colors.white
                                    : const Color(0xFFD1DFDC),
                                fontWeight: isOn
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => _bukaTautanDialog('Lihat Situs Publik', '/'),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          '← Lihat situs',
                          style: TextStyle(
                            color: Color(0xFFB8CCC8),
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: _confirmLogout,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Keluar',
                          style: TextStyle(
                            color: Color(0xFFB8CCC8),
                            fontSize: 13.5,
                          ),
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
              backgroundColor: _sidebarBg,
              foregroundColor: Colors.white,
              title: const Text(
                'Admin · Singgah Medan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              actions: [
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: _loadDashboardData,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      drawer: isWide ? null : Drawer(child: buildSidebar(inDrawer: true)),
      body: Row(
        children: [
          if (isWide) buildSidebar(),
          Expanded(
            child: RefreshIndicator(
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
      'pesan' => _buildPesanSection(),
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
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Ringkasan',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                fontFamily: 'Georgia',
                color: _textDark,
              ),
            ),
            IconButton(
              tooltip: 'Muat ulang data',
              onPressed: _loadDashboardData,
              icon: const Icon(Icons.refresh, color: _brandTeal),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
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
                  : w >= 480
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: w >= 760 ? 2.15 : 2.3,
                children: [
                  _StatCard(
                    value: '$_countHotel',
                    title: 'Hotel',
                    subtitle: '$_countGeo sudah punya koordinat',
                    onTap: () => _selectMenu('hotel'),
                  ),
                  _StatCard(
                    value: '$_countPesanBaru',
                    title: 'Pesan baru',
                    subtitle: 'dari $_countPesan pesan',
                    onTap: () => _selectMenu('pesan'),
                  ),
                  _StatCard(
                    value: '$_countUlasan',
                    title: 'Ulasan pengunjung',
                    onTap: () => _selectMenu('ulasan'),
                  ),
                  _StatCard(
                    value: '$_countPengguna',
                    title: 'Pengguna',
                    onTap: () => _selectMenu('pengguna'),
                  ),
                  _StatCard(
                    value: '$_countKuliner',
                    title: 'Data kuliner',
                    subtitle: 'sinkron: $_kulinerSyncTerakhir',
                    onTap: () => _selectMenu('kuliner'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _pillButton(
                label: 'Cetak Laporan Rekap Hotel',
                icon: Icons.print_outlined,
                onPressed: () => _bukaTautanDialog(
                  'Cetak Laporan Rekap Hotel',
                  '/admin/laporan/hotel',
                ),
              ),
              _pillButton(
                label: 'Cetak Rekapitulasi Pesan Tamu',
                icon: Icons.print_outlined,
                onPressed: () => _bukaTautanDialog(
                  'Cetak Rekapitulasi Pesan Tamu',
                  '/admin/laporan/pesan',
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Text(
            'Pesan terbaru',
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
                        'PENGIRIM',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _textMuted,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'STATUS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _textMuted,
                        ),
                      ),
                    ),
                  ],
                  rows: _pesanList.isEmpty
                      ? const [
                          DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  'Belum ada pesan.',
                                  style: TextStyle(color: _textMuted),
                                ),
                              ),
                              DataCell(Text('—')),
                              DataCell(Text('—')),
                              DataCell(Text('—')),
                            ],
                          ),
                        ]
                      : _pesanList.take(5).map((p) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text((p['created_at'] ?? '-').toString()),
                              ),
                              DataCell(
                                Text((p['hotel_nama'] ?? '-').toString()),
                              ),
                              DataCell(Text((p['nama'] ?? '-').toString())),
                              DataCell(
                                _statusChip((p['status'] ?? 'baru').toString()),
                              ),
                            ],
                          );
                        }).toList(),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // 2. PESAN MASUK (persis admin/pesan.php)
  // ===========================================================================
  Widget _buildPesanSection() {
    const tabs = [
      ('', 'Semua'),
      ('baru', 'Baru'),
      ('diproses', 'Diproses'),
      ('selesai', 'Selesai'),
    ];

    final filtered = _pesanStatusFilter.isEmpty
        ? _pesanList
        : _pesanList.where((p) => p['status'] == _pesanStatusFilter).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            const Text(
              'Pesan & Tanya Hotel',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                fontFamily: 'Georgia',
                color: _textDark,
              ),
            ),
            _pillButton(
              label: 'Cetak Rekap Pesan',
              icon: Icons.print_outlined,
              onPressed: () => _bukaTautanDialog(
                'Cetak Rekapitulasi Pesan Tamu',
                '/admin/laporan/pesan',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: tabs.map((t) {
            final (val, label) = t;
            final isOn = _pesanStatusFilter == val;
            return ChoiceChip(
              label: Text(label),
              selected: isOn,
              selectedColor: _brandTeal,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: isOn ? Colors.white : _textDark,
              ),
              onSelected: (_) => setState(() => _pesanStatusFilter = val),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          _whitePanel(
            child: const Text(
              'Tidak ada pesan.',
              style: TextStyle(color: _textMuted),
            ),
          )
        else
          ...filtered.map((p) => _buildPesanCard(p)),
      ],
    );
  }

  Widget _buildPesanCard(AdminRow p) {
    final replyCtrl = TextEditingController(
      text: (p['balasan_admin'] ?? '').toString(),
    );
    String selectedStatus = (p['status'] ?? 'baru').toString();

    return StatefulBuilder(
      builder: (context, setCardState) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _whitePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${p['nama']} · ${p['email'] ?? 'tanpa email'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tujuan: ${p['hotel_nama']} · ${p['created_at']}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: _textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _statusChip(selectedStatus),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _pageBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pertanyaan / Pesan Tamu:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text((p['pesan'] ?? '(tanpa pesan)').toString()),
                    ],
                  ),
                ),
                const Divider(height: 22),
                const Text(
                  'Balasan Pengelola / Catatan Admin:',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: replyCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Tulis balasan untuk tamu ini (mis: Kamar tersedia, silakan konfirmasi ke WA...)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    DropdownButton<String>(
                      value:
                          [
                            'baru',
                            'diproses',
                            'selesai',
                          ].contains(selectedStatus)
                          ? selectedStatus
                          : 'baru',
                      items: const [
                        DropdownMenuItem(value: 'baru', child: Text('Baru')),
                        DropdownMenuItem(
                          value: 'diproses',
                          child: Text('Diproses'),
                        ),
                        DropdownMenuItem(
                          value: 'selesai',
                          child: Text('Selesai'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setCardState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () async {
                        final id = _toInt(p['id']);
                        final msg = await widget.apiService.updateAdminPesan(
                          id: id,
                          status: selectedStatus,
                          balasanAdmin: replyCtrl.text,
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(msg),
                            backgroundColor: _brandTeal,
                          ),
                        );
                        await _loadDashboardData();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFB45309),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Simpan & Balas'),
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
    EdgeInsetsGeometry padding = const EdgeInsets.all(22),
  }) {
    return Container(
      padding: padding,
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
      child: child,
    );
  }

  Widget _pillButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _brandTeal,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: const StadiumBorder(),
      ),
      icon: Icon(icon, size: 17),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
      ),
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
  final VoidCallback onTap;

  const _StatCard({
    required this.value,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE6E1D6)),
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
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Georgia',
                  color: Color(0xFF14534B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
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
                    fontSize: 12.5,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
