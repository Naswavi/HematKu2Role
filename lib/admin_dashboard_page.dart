import 'package:flutter/material.dart';

import 'account_model.dart';
import 'announcement_model.dart';
import 'category_model.dart';
import 'database_helper.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    super.key,
    required this.account,
    required this.onAccountUpdated,
    required this.onSignOut,
  });

  final AccountModel account;
  final ValueChanged<AccountModel> onAccountUpdated;
  final Future<void> Function() onSignOut;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  static const Color _green = Color(0xFF245B4A);
  static const Color _mint = Color(0xFFE8F2ED);
  static const Color _bg = Color(0xFFF7F8F6);

  int _currentTab = 0;
  bool _isLoading = true;
  String? _error;

  late AccountModel _adminAccount;
  List<AccountModel> _users = [];
  List<CategoryModel> _categories = [];
  List<AnnouncementModel> _announcements = [];

  String _userFilter = 'Semua';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _adminAccount = widget.account;
    _loadAll();
  }

  @override
  void didUpdateWidget(covariant AdminDashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.account != widget.account) {
      _adminAccount = widget.account;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        DatabaseHelper.instance.getAllUsers(),
        DatabaseHelper.instance.getAdminCategories(seedIfEmpty: true),
        DatabaseHelper.instance.getAllAnnouncements(),
      ]);

      if (!mounted) return;
      setState(() {
        _users = results[0] as List<AccountModel>;
        _categories = results[1] as List<CategoryModel>;
        _announcements = results[2] as List<AnnouncementModel>;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Bad state: ', '');
        _isLoading = false;
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // =========================================================
  // AKSI KELOLA PENGGUNA
  // =========================================================

  Future<void> _toggleUserRole(AccountModel target) async {
    final nextRole = target.isAdmin ? 'user' : 'admin';
    final nextLabel = nextRole == 'admin' ? 'Admin' : 'Pengguna';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Role Pengguna?'),
        content: Text(
          'Ubah role "${target.name}" (${target.email}) menjadi $nextLabel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: _green),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DatabaseHelper.instance.updateUserRole(
        targetUid: target.id,
        role: nextRole,
      );
      _showSnack('Role ${target.name} berhasil diubah menjadi $nextLabel.');
      await _loadAll();
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _toggleUserStatus(AccountModel target) async {
    final nextStatus = !target.isActive;
    final actionText = nextStatus ? 'Aktifkan' : 'Nonaktifkan';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$actionText Akun?'),
        content: Text(
          nextStatus
              ? 'Akun "${target.name}" akan diaktifkan kembali dan dapat login.'
              : 'Akun "${target.name}" akan dinonaktifkan dan tidak bisa masuk ke aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: nextStatus ? _green : const Color(0xFFD95C5C),
            ),
            child: Text(actionText),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DatabaseHelper.instance.updateUserActiveStatus(
        targetUid: target.id,
        isActive: nextStatus,
      );
      _showSnack(
        'Akun ${target.name} berhasil ${nextStatus ? 'diaktifkan' : 'dinonaktifkan'}.',
      );
      await _loadAll();
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  // =========================================================
  // AKSI KELOLA KATEGORI GLOBAL
  // =========================================================

  Future<void> _openCategoryDialog({CategoryModel? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    var selectedIconKey = existing?.iconKey ?? 'restaurant';

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'Tambah Kategori Global' : 'Edit Kategori',
              ),
              content: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama kategori',
                          hintText: 'Contoh: Kesehatan, Kos, Belanja',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Pilih Ikon',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kCategoryIcons.entries.map((entry) {
                          final selected = selectedIconKey == entry.key;
                          return InkWell(
                            onTap: () {
                              setDialogState(() {
                                selectedIconKey = entry.key;
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: selected ? _green : _mint,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Tooltip(
                                message:
                                    kCategoryIconLabels[entry.key] ?? entry.key,
                                child: Icon(
                                  entry.value,
                                  color: selected ? Colors.white : _green,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) return;
                    Navigator.pop(context, true);
                  },
                  style: FilledButton.styleFrom(backgroundColor: _green),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    final submittedName = nameController.text.trim();
    nameController.dispose();

    if (saved != true || submittedName.isEmpty) return;

    try {
      if (existing == null) {
        await DatabaseHelper.instance.addCategory(
          name: submittedName,
          iconKey: selectedIconKey,
        );
        _showSnack('Kategori "$submittedName" berhasil ditambahkan.');
      } else {
        await DatabaseHelper.instance.updateCategory(
          id: existing.id,
          name: submittedName,
          iconKey: selectedIconKey,
        );
        _showSnack('Kategori "$submittedName" berhasil diperbarui.');
      }
      await _loadAll();
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kategori?'),
        content: Text(
          'Kategori "${category.name}" akan dihapus dari daftar kategori global pengguna.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD95C5C),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DatabaseHelper.instance.deleteCategory(category.id);
      _showSnack('Kategori "${category.name}" dihapus.');
      await _loadAll();
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  // =========================================================
  // AKSI KELOLA PENGUMUMAN / TIPS HEMAT
  // =========================================================

  Future<void> _openAnnouncementDialog() async {
    final titleController = TextEditingController();
    final messageController = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buat Pengumuman / Tips Hemat'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  hintText: 'Contoh: Tips Hemat Minggu Ini',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: messageController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Isi pesan',
                  hintText:
                      'Pesan ini akan tampil di Beranda semua pengguna aktif.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (titleController.text.trim().isEmpty ||
                  messageController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(context, true);
            },
            style: FilledButton.styleFrom(backgroundColor: _green),
            child: const Text('Terbitkan'),
          ),
        ],
      ),
    );

    final title = titleController.text.trim();
    final message = messageController.text.trim();
    titleController.dispose();
    messageController.dispose();

    if (saved != true || title.isEmpty || message.isEmpty) return;

    try {
      await DatabaseHelper.instance.addAnnouncement(
        title: title,
        message: message,
        createdByName: _adminAccount.name,
      );
      _showSnack('Pengumuman berhasil diterbitkan ke Beranda pengguna.');
      await _loadAll();
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _toggleAnnouncement(AnnouncementModel item, bool value) async {
    try {
      await DatabaseHelper.instance.toggleAnnouncementStatus(
        id: item.id,
        isActive: value,
      );
      await _loadAll();
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _deleteAnnouncement(AnnouncementModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pengumuman?'),
        content: Text('Hapus "${item.title}" dari daftar pengumuman?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD95C5C),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DatabaseHelper.instance.deleteAnnouncement(item.id);
      _showSnack('Pengumuman dihapus.');
      await _loadAll();
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _editAdminProfile() async {
    final updated = await Navigator.pushNamed<AccountModel>(
      context,
      '/profile-info',
    );
    if (updated != null && mounted) {
      setState(() {
        _adminAccount = updated;
      });
      widget.onAccountUpdated(updated);
    }
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun Admin?'),
        content: const Text(
          'Kamu akan kembali ke halaman login dan dapat masuk dengan akun lain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD95C5C),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (shouldSignOut == true) {
      await widget.onSignOut();
    }
  }

  // =========================================================
  // BUILD UI
  // =========================================================

  String get _appBarTitle {
    switch (_currentTab) {
      case 1:
        return 'Kelola Pengguna';
      case 2:
        return 'Kategori Global';
      case 3:
        return 'Pengumuman & Profil';
      default:
        return 'Panel Admin HematKu';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _appBarTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: _loadAll,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 46,
                      color: Color(0xFFD95C5C),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat data Admin.',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _loadAll,
                      style: FilledButton.styleFrom(backgroundColor: _green),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : IndexedStack(
              index: _currentTab,
              children: [
                _buildOverviewTab(),
                _buildUsersTab(),
                _buildCategoriesTab(),
                _buildAnnouncementsAndProfileTab(),
              ],
            ),
      floatingActionButton: _currentTab == 2
          ? FloatingActionButton.extended(
              onPressed: () => _openCategoryDialog(),
              backgroundColor: _green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Kategori'),
            )
          : _currentTab == 3
          ? FloatingActionButton.extended(
              onPressed: _openAnnouncementDialog,
              backgroundColor: _green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.campaign_outlined),
              label: const Text('Pengumuman'),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTab,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: _green,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentTab = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Ringkasan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Pengguna',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category_outlined),
            activeIcon: Icon(Icons.category),
            label: 'Kategori',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.campaign_outlined),
            activeIcon: Icon(Icons.campaign),
            label: 'Info & Akun',
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TAB 0: RINGKASAN
  // =========================================================

  Widget _buildOverviewTab() {
    final totalUsers = _users.length;
    final activeUsers = _users.where((u) => u.isActive).length;
    final adminCount = _users.where((u) => u.isAdmin).length;
    final activeAnnouncements = _announcements.where((a) => a.isActive).length;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white24,
                      child: Icon(
                        Icons.admin_panel_settings,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${_adminAccount.name}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _adminAccount.email,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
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
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'ADMIN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Kelola pengguna, kategori transaksi global, dan pengumuman aplikasi HematKu.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _statCard(
                  icon: Icons.people,
                  label: 'Total Pengguna',
                  value: '$totalUsers',
                  subtitle: '$adminCount Admin • ${totalUsers - adminCount} User',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  icon: Icons.verified_user,
                  label: 'Akun Aktif',
                  value: '$activeUsers',
                  subtitle: '${totalUsers - activeUsers} nonaktif',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _statCard(
                  icon: Icons.category,
                  label: 'Kategori Global',
                  value: '${_categories.length}',
                  subtitle: 'Dipakai semua user',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  icon: Icons.campaign,
                  label: 'Pengumuman Aktif',
                  value: '$activeAnnouncements',
                  subtitle: 'Dari ${_announcements.length} total',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Aksi Cepat',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openCategoryDialog(),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Tambah Kategori'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openAnnouncementDialog,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _green,
                    side: const BorderSide(color: _green),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.campaign_outlined),
                  label: const Text('Buat Pengumuman'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, color: _green),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Privasi terjaga: Admin hanya mengelola akun, kategori global, dan pengumuman. Catatan transaksi pribadi setiap pengguna tetap privat dan tidak dapat diakses Admin.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF1E473A)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: _mint,
            child: Icon(icon, color: _green, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TAB 1: KELOLA PENGGUNA
  // =========================================================

  Widget _buildUsersTab() {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _users.where((user) {
      if (_userFilter == 'Admin' && !user.isAdmin) return false;
      if (_userFilter == 'Pengguna' && user.isAdmin) return false;
      if (_userFilter == 'Nonaktif' && user.isActive) return false;
      if (query.isNotEmpty) {
        final matchName = user.name.toLowerCase().contains(query);
        final matchEmail = user.email.toLowerCase().contains(query);
        if (!matchName && !matchEmail) return false;
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari nama atau email pengguna...',
              prefixIcon: const Icon(Icons.search, color: _green),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Admin', 'Pengguna', 'Nonaktif'].map((chip) {
                final selected = _userFilter == chip;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(chip),
                    selected: selected,
                    selectedColor: _mint,
                    labelStyle: TextStyle(
                      color: selected ? _green : Colors.black87,
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _userFilter = chip;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Tidak ada pengguna yang cocok.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...filtered.map(_userCard),
        ],
      ),
    );
  }

  Widget _userCard(AccountModel user) {
    final isSelf = user.id == _adminAccount.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: user.isAdmin ? _green : _mint,
                child: Icon(
                  user.isAdmin ? Icons.admin_panel_settings : Icons.person,
                  color: user.isAdmin ? Colors.white : _green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.name + (isSelf ? ' (Anda)' : ''),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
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
              _badge(
                user.roleLabel,
                user.isAdmin ? _green : const Color(0xFF3E6B89),
              ),
              _badge(
                user.isActive ? 'Aktif' : 'Nonaktif',
                user.isActive
                    ? const Color(0xFF2E8B57)
                    : const Color(0xFFD95C5C),
              ),
            ],
          ),
          if (!isSelf) ...[
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _toggleUserRole(user),
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: Text(
                      user.isAdmin ? 'Jadikan User' : 'Jadikan Admin',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _green,
                      side: const BorderSide(color: _green),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _toggleUserStatus(user),
                    icon: Icon(
                      user.isActive
                          ? Icons.block_outlined
                          : Icons.check_circle_outline,
                      size: 18,
                    ),
                    label: Text(user.isActive ? 'Nonaktifkan' : 'Aktifkan'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: user.isActive
                          ? const Color(0xFFD95C5C)
                          : const Color(0xFF2E8B57),
                      side: BorderSide(
                        color: user.isActive
                            ? const Color(0xFFD95C5C)
                            : const Color(0xFF2E8B57),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // =========================================================
  // TAB 2: KELOLA KATEGORI GLOBAL
  // =========================================================

  Widget _buildCategoriesTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          const Text(
            'Daftar kategori di bawah ini langsung tampil di halaman Tambah & Edit Transaksi milik semua pengguna.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (_categories.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Belum ada kategori. Tekan + Kategori untuk menambahkan.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ..._categories.map((category) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _mint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(category.icon, color: _green),
                  ),
                  title: Text(
                    category.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    kCategoryIconLabels[category.iconKey] ?? category.iconKey,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit kategori',
                        onPressed: () =>
                            _openCategoryDialog(existing: category),
                        icon: const Icon(Icons.edit_outlined, color: _green),
                      ),
                      IconButton(
                        tooltip: 'Hapus kategori',
                        onPressed: () => _deleteCategory(category),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFD95C5C),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  // =========================================================
  // TAB 3: PENGUMUMAN & PROFIL ADMIN
  // =========================================================

  Widget _buildAnnouncementsAndProfileTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          const Text(
            'Pengumuman & Tips Hemat',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pengumuman yang aktif akan muncul sebagai banner di Beranda semua pengguna.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 14),
          if (_announcements.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: const Text(
                'Belum ada pengumuman. Tekan tombol + Pengumuman untuk membuat info atau tips hemat.',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            )
          else
            ..._announcements.map((item) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Switch(
                          value: item.isActive,
                          activeThumbColor: _green,
                          onChanged: (value) =>
                              _toggleAnnouncement(item, value),
                        ),
                        IconButton(
                          tooltip: 'Hapus pengumuman',
                          onPressed: () => _deleteAnnouncement(item),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Color(0xFFD95C5C),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      item.message,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Oleh ${item.createdByName} • ${item.isActive ? 'Aktif' : 'Nonaktif'}',
                      style: const TextStyle(color: Colors.grey, fontSize: 11.5),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 24),
          const Text(
            'Akun Admin',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: _mint,
                    child: Icon(Icons.person_outline, color: _green),
                  ),
                  title: const Text(
                    'Informasi Profil',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('${_adminAccount.name} (${_adminAccount.email})'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _editAdminProfile,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFE9E9),
                    child: Icon(Icons.logout, color: Color(0xFFD95C5C)),
                  ),
                  title: const Text(
                    'Keluar dari Akun',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFD95C5C),
                    ),
                  ),
                  subtitle: const Text('Ganti akun atau masuk sebagai Pengguna'),
                  onTap: _confirmSignOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
