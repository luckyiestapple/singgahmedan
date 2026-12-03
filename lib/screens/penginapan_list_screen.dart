import 'package:material_ui/material_ui.dart';

import '../models/api_exception.dart';
import '../models/penginapan_model.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import '../utils/formatters.dart';
import 'penginapan_detail_screen.dart';
import 'penginapan_form_screen.dart';

/// Halaman utama App 2 (Flutter): menampilkan daftar penginapan yang dibuat
/// dari App 1 (Web) beserta integrasi data kuliner, dengan fokus aksi
/// Update Data agar perubahan langsung tersinkron ke App 1.
class PenginapanListScreen extends StatefulWidget {
  final AuthSession session;
  final ApiService apiService;

  const PenginapanListScreen({
    super.key,
    required this.session,
    required this.apiService,
  });

  @override
  State<PenginapanListScreen> createState() => _PenginapanListScreenState();
}

class _PenginapanListScreenState extends State<PenginapanListScreen> {
  final _searchController = TextEditingController();
  List<PenginapanModel> _items = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedStatus = 'semua';

  static const _statusFilters = [
    ('semua', 'Semua'),
    ('tersedia', 'Tersedia'),
    ('penuh', 'Penuh'),
    ('perbaikan', 'Perbaikan'),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.apiService.fetchPenginapan(
        search: _searchController.text,
        status: _selectedStatus,
      );
      if (!mounted) return;
      setState(() {
        _items = result;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal memuat data penginapan.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openCreateForm() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PenginapanFormScreen(apiService: widget.apiService),
      ),
    );
    if (changed == true) {
      await _loadData();
    }
  }

  Future<void> _openEditForm(PenginapanModel item) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PenginapanFormScreen(
          apiService: widget.apiService,
          initialData: item,
        ),
      ),
    );
    if (changed == true) {
      await _loadData();
    }
  }

  Future<void> _openDetail(PenginapanModel item) async {
    final isAdmin = widget.session.user?.isAdmin ?? false;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PenginapanDetailScreen(
          apiService: widget.apiService,
          penginapan: item,
          isAdmin: isAdmin,
        ),
      ),
    );
    if (changed == true) {
      await _loadData();
    }
  }

  Future<void> _confirmDelete(PenginapanModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Penginapan'),
        content: Text(
          'Yakin ingin menghapus "${item.namaPenginapan}"? '
          'Jika masih memiliki relasi aktif di database, server akan menolak penghapusan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final msg = await widget.apiService.deletePenginapan(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      await _loadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _logout() async {
    await widget.apiService.logout();
  }

  static const Color _pageBg = Color(0xFFF6F3EC);
  static const Color _brandDark = Color(0xFF0E4740);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _accentGold = Color(0xFFD9A84E);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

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

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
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
            Image.asset('logo.png', height: 32, fit: BoxFit.contain),
            const SizedBox(width: 10),
            const Text(
              'Kelola Hotel',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      floatingActionButton: (user?.isAdmin ?? false)
          ? FloatingActionButton.extended(
              onPressed: _openCreateForm,
              backgroundColor: _brandTeal,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Tambah Hotel',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_brandDark, _brandTeal],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _loadData(),
                    decoration: InputDecoration(
                      hintText: 'Cari nama penginapan atau alamat...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _brandTeal,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _loadData();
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
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _statusFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final (value, label) = _statusFilters[index];
                final selected = _selectedStatus == value;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  selectedColor: _brandTeal,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: selected ? _brandTeal : _borderSoft),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : _textDark,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedStatus = value);
                    _loadData();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              color: _brandTeal,
              onRefresh: _loadData,
              child: _buildBody(theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.cloud_off, size: 56, color: theme.colorScheme.error),
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      final isFiltering =
          _searchController.text.trim().isNotEmpty ||
          _selectedStatus != 'semua';

      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(
            isFiltering ? Icons.search_off : Icons.hotel_class_outlined,
            size: 56,
            color: Colors.grey,
          ),
          const SizedBox(height: 12),
          Text(
            isFiltering
                ? 'Data hotel tidak tersedia / tidak ditemukan untuk pencarian tersebut.'
                : 'Belum ada data penginapan.\nTarik ke bawah untuk menyinkronkan data dari App 1 (Web).',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          if (isFiltering) ...[
            const SizedBox(height: 16),
            Center(
              child: FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _selectedStatus = 'semua';
                  });
                  _loadData();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reset Pencarian'),
              ),
            ),
          ],
        ],
      );
    }

    final isAdmin = widget.session.user?.isAdmin ?? false;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = _items[index];
        return _PenginapanCard(
          item: item,
          fotoUrl: _resolveFotoUrl(item.foto),
          isAdmin: isAdmin,
          onTap: () => _openDetail(item),
          onEdit: () => _openEditForm(item),
          onDelete: () => _confirmDelete(item),
        );
      },
    );
  }
}

class _PenginapanCard extends StatelessWidget {
  final PenginapanModel item;
  final String? fotoUrl;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PenginapanCard({
    required this.item,
    required this.fotoUrl,
    required this.isAdmin,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _accentGold = Color(0xFFD9A84E);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  @override
  Widget build(BuildContext context) {
    final hasBreakfast = item.sarapan.toLowerCase() != 'tidak';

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
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: fotoUrl != null
                        ? Image.network(
                            fotoUrl!,
                            width: 68,
                            height: 68,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _thumbPlaceholder(),
                          )
                        : _thumbPlaceholder(),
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
                                item.kecamatan.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: _brandTeal,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            if (item.rating != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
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
                                      size: 13,
                                      color: _accentGold,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      item.rating!.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.namaPenginapan,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: _textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.alamat,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _textMuted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: hasBreakfast
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.free_breakfast_outlined,
                          size: 13,
                          color: hasBreakfast
                              ? const Color(0xFF166534)
                              : const Color(0xFF4B5563),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Sarapan: ${item.sarapan}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: hasBreakfast
                                ? const Color(0xFF166534)
                                : const Color(0xFF4B5563),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F3EC),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'v${item.version}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 18, color: _borderSoft),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Update: ${formatDateTimeShort(item.updatedAt)}',
                      style: const TextStyle(fontSize: 11.5, color: _textMuted),
                    ),
                  ),
                  if (isAdmin) ...[
                    FilledButton.tonalIcon(
                      onPressed: onEdit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _brandTeal.withValues(alpha: 0.12),
                        foregroundColor: _brandTeal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Hapus',
                      onPressed: onDelete,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbPlaceholder() {
    return Container(
      width: 68,
      height: 68,
      color: _brandTeal.withValues(alpha: 0.1),
      alignment: Alignment.center,
      child: const Icon(Icons.hotel_rounded, color: _brandTeal, size: 28),
    );
  }
}
