import 'package:flutter/material.dart';

import 'announcement_model.dart';
import 'category_model.dart';
import 'database_helper.dart';
import 'transaction_model.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<TransactionModel> transactions = [];
  List<AnnouncementModel> announcements = [];

  int pemasukan = 0;
  int pengeluaran = 0;
  int saldo = 0;

  String rupiah(int angka) {
    return 'Rp ${angka.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  @override
  void initState() {
    super.initState();
    loadDashboardData();
  }

  Future<void> loadDashboardData() async {
    final results = await Future.wait([
      DatabaseHelper.instance.getTransactions(),
      DatabaseHelper.instance.getActiveAnnouncements(),
    ]);

    final data = results[0] as List<TransactionModel>;
    final activeAnnouncements = results[1] as List<AnnouncementModel>;

    int totalPemasukan = 0;
    int totalPengeluaran = 0;

    for (final transaction in data) {
      if (transaction.type == 'Pemasukan') {
        totalPemasukan += transaction.amount;
      } else {
        totalPengeluaran += transaction.amount;
      }
    }

    if (!mounted) return;

    setState(() {
      transactions = data;
      announcements = activeAnnouncements;
      pemasukan = totalPemasukan;
      pengeluaran = totalPengeluaran;
      saldo = totalPemasukan - totalPengeluaran;
    });
  }

  Future<void> _openAddTransaction() async {
    await Navigator.pushNamed(context, '/add-transaction');
    if (mounted) {
      await loadDashboardData();
    }
  }

  double get _saldoRatio {
    if (pemasukan <= 0) return 0;
    return (saldo / pemasukan).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final saldoPercent = (_saldoRatio * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF245B4A),
        elevation: 0,
        title: const Text(
          'HematKu',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.notifications_none, color: Colors.white),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // PENGUMUMAN / TIPS DARI ADMIN (JIKA ADA)
              if (announcements.isNotEmpty) ...[
                _announcementCard(announcements.first),
                const SizedBox(height: 16),
              ],

              // SALDO CARD
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFF245B4A),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sisa Saldo',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rupiah(saldo),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: pemasukan <= 0 ? 0 : _saldoRatio,
                        minHeight: 8,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFB8E0D2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pemasukan <= 0
                          ? 'Belum ada pemasukan tercatat'
                          : '$saldoPercent% tersisa dari total pemasukan',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // PEMASUKAN & PENGELUARAN
              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      icon: Icons.arrow_downward,
                      title: 'Pemasukan',
                      amount: pemasukan,
                      iconColor: const Color(0xFF2E8B57),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _summaryCard(
                      icon: Icons.arrow_upward,
                      title: 'Pengeluaran',
                      amount: pengeluaran,
                      iconColor: const Color(0xFFD95C5C),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // TRANSAKSI TERBARU
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Transaksi Terbaru',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/transaction');
                    },
                    child: const Text(
                      'Lihat Semua',
                      style: TextStyle(color: Color(0xFF245B4A)),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              if (transactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'Belum ada transaksi. Tekan + untuk menambahkan.',
                      style: TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final transaction in transactions.take(4))
                  _transactionItem(
                    icon: categoryIconByName(transaction.category),
                    title: transaction.title,
                    category: transaction.category,
                    amount: transaction.amount,
                    isIncome: transaction.type == 'Pemasukan',
                  ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF245B4A),
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          if (index == 1) {
            Navigator.pushReplacementNamed(context, '/transaction');
          } else if (index == 2) {
            Navigator.pushReplacementNamed(context, '/chart');
          } else if (index == 3) {
            Navigator.pushReplacementNamed(context, '/profile');
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart),
            label: 'Grafik',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddTransaction,
        backgroundColor: const Color(0xFF245B4A),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _announcementCard(AnnouncementModel announcement) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2ED),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF245B4A).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFF245B4A),
            child: Icon(Icons.campaign, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announcement.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E473A),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  announcement.message,
                  style: const TextStyle(
                    color: Color(0xFF2B5246),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard({
    required IconData icon,
    required String title,
    required int amount,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: iconColor.withValues(alpha: 0.12),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 5),
          Text(
            rupiah(amount),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _transactionItem({
    required IconData icon,
    required String title,
    required String category,
    required int amount,
    required bool isIncome,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: isIncome
                  ? const Color(0xFFE5F4EC)
                  : const Color(0xFFFFE9E9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: isIncome
                  ? const Color(0xFF2E8B57)
                  : const Color(0xFFD95C5C),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'} ${rupiah(amount)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isIncome
                  ? const Color(0xFF2E8B57)
                  : const Color(0xFFD95C5C),
            ),
          ),
        ],
      ),
    );
  }
}
