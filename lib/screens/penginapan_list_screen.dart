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

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SinggahMedan'),
            if (user != null)
              Text(
                '${user.name} (${user.role})',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang dari API',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: (user?.isAdmin ?? false)
          ? FloatingActionButton.extended(
              onPressed: _openCreateForm,
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _loadData(),
              decoration: InputDecoration(
                hintText: 'Cari nama penginapan atau alamat...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          _loadData();
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 44,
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
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _PenginapanCard({
    required this.item,
    required this.isAdmin,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  Color _statusColor(String status) {
    return switch (status.toLowerCase()) {
      'tersedia' => Colors.green,
      'penuh' => Colors.orange,
      'perbaikan' => Colors.red,
      _ => Colors.blueGrey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _statusColor(item.status);

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                          item.namaPenginapan,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.tipe} • ${item.alamat}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      item.status.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _InfoBadge(
                    icon: Icons.payments_outlined,
                    label: '${formatRupiah(item.hargaPerMalam)}/malam',
                  ),
                  _InfoBadge(
                    icon: Icons.bed_outlined,
                    label:
                        '${item.kamarTersedia}/${item.jumlahKamar} kamar tersedia',
                  ),
                  _InfoBadge(icon: Icons.history, label: 'v${item.version}'),
                ],
              ),
              if (item.kuliner != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer.withValues(
                      alpha: 0.5,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.restaurant_menu,
                        size: 16,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Kuliner Terintegrasi: ${item.kuliner!.namaKuliner} (${item.kuliner!.kategori})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Update: ${formatDateTimeShort(item.updatedAt)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (isAdmin) ...[
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Update'),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.delete_outline,
                        color: theme.colorScheme.error,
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
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
