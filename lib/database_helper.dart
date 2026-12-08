import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'account_model.dart';
import 'announcement_model.dart';
import 'category_model.dart';
import 'firebase_options.dart';
import 'transaction_model.dart';

/// Lapisan data HematKu berbasis Firebase dengan dukungan 2 role (Admin & Pengguna).
///
/// - Login/daftar: Firebase Authentication (email + kata sandi)
/// - Profil, role, dan status akun: Cloud Firestore `users/{uid}`
/// - Transaksi pribadi pengguna: Cloud Firestore `users/{uid}/transactions/{id}`
/// - Kategori global (dikelola Admin): Cloud Firestore `categories/{id}`
/// - Pengumuman / tips hemat (dikelola Admin): Cloud Firestore `announcements/{id}`
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  DatabaseHelper._init();

  Future<void>? _initFuture;

  Future<void> _ensureInitialized() {
    return _initFuture ??= () async {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    }();
  }

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _users.doc(uid);

  CollectionReference<Map<String, dynamic>> _transactions(String uid) =>
      _userDoc(uid).collection('transactions');

  CollectionReference<Map<String, dynamic>> get _categories =>
      _db.collection('categories');

  CollectionReference<Map<String, dynamic>> get _announcements =>
      _db.collection('announcements');

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Silakan login terlebih dahulu.');
    }
    return user;
  }

  Future<void> _write(Future<void> operation) async {
    try {
      await operation.timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // Tersimpan di antrean lokal dan akan tersinkron saat online.
    }
  }

  String _authMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'operation-not-allowed':
        return 'Login Email/Password belum diaktifkan di Firebase Console.';
      case 'requires-recent-login':
        return 'Demi keamanan, keluar lalu masuk lagi sebelum mengubah email.';
      default:
        return error.message ?? 'Terjadi kesalahan (${error.code}).';
    }
  }

  AccountModel _accountFromDoc(
    String uid,
    Map<String, dynamic>? data, {
    String? fallbackEmail,
    String? fallbackName,
  }) {
    final email = (data?['email'] as String?) ?? fallbackEmail ?? '';
    final name =
        (data?['name'] as String?) ??
        fallbackName ??
        (email.isNotEmpty ? email.split('@').first : 'Pengguna');
    final rawRole = ((data?['role'] as String?) ?? 'user').toLowerCase();
    final role = rawRole == 'admin' ? 'admin' : 'user';
    final isActive = (data?['isActive'] as bool?) ?? true;
    final transactionNotifications =
        (data?['transactionNotifications'] as bool?) ?? true;
    final monthlySummaryNotifications =
        (data?['monthlySummaryNotifications'] as bool?) ?? true;
    final createdAt = (data?['createdAt'] as num?)?.toInt();

    return AccountModel(
      id: uid,
      name: name,
      email: email,
      role: role,
      isActive: isActive,
      transactionNotifications: transactionNotifications,
      monthlySummaryNotifications: monthlySummaryNotifications,
      createdAt: createdAt,
    );
  }

  Future<AccountModel> _loadAccount(
    User user, {
    String? fallbackName,
    bool createIfMissing = false,
    bool rejectInactive = true,
  }) async {
    Map<String, dynamic>? data;
    var exists = false;
    try {
      final snapshot = await _userDoc(user.uid).get();
      data = snapshot.data();
      exists = snapshot.exists;
    } catch (_) {
      // Offline dan belum ada cache: pakai data dari akun Auth.
    }

    final email = user.email ?? (data?['email'] as String?) ?? '';
    final name =
        (data?['name'] as String?) ??
        user.displayName ??
        fallbackName ??
        (email.isNotEmpty ? email.split('@').first : 'Pengguna');
    final transactionNotifications =
        (data?['transactionNotifications'] as bool?) ?? true;
    final monthlySummaryNotifications =
        (data?['monthlySummaryNotifications'] as bool?) ?? true;

    if (createIfMissing && !exists && data == null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await _write(
        _userDoc(user.uid).set({
          'name': name,
          'email': email,
          'role': 'user',
          'isActive': true,
          'transactionNotifications': transactionNotifications,
          'monthlySummaryNotifications': monthlySummaryNotifications,
          'createdAt': now,
        }),
      );
      data = {
        'name': name,
        'email': email,
        'role': 'user',
        'isActive': true,
        'transactionNotifications': transactionNotifications,
        'monthlySummaryNotifications': monthlySummaryNotifications,
        'createdAt': now,
      };
    }

    final account = _accountFromDoc(
      user.uid,
      data,
      fallbackEmail: email,
      fallbackName: name,
    );

    if (rejectInactive && !account.isActive) {
      await _auth.signOut();
      throw StateError(
        'Akun ini sedang dinonaktifkan oleh admin. Hubungi administrator.',
      );
    }

    return account;
  }

  Future<AccountModel> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    await _ensureInitialized();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();
    final now = DateTime.now().millisecondsSinceEpoch;

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final user = credential.user!;
      await user.updateDisplayName(trimmedName);
      await _write(
        _userDoc(user.uid).set({
          'name': trimmedName,
          'email': normalizedEmail,
          'role': 'user',
          'isActive': true,
          'transactionNotifications': true,
          'monthlySummaryNotifications': true,
          'createdAt': now,
        }),
      );
      return AccountModel(
        id: user.uid,
        name: trimmedName,
        email: normalizedEmail,
        role: 'user',
        isActive: true,
        transactionNotifications: true,
        monthlySummaryNotifications: true,
        createdAt: now,
      );
    } on FirebaseAuthException catch (error) {
      throw StateError(_authMessage(error));
    }
  }

  Future<AccountModel> login({
    required String email,
    required String password,
  }) async {
    await _ensureInitialized();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      return await _loadAccount(credential.user!, createIfMissing: true);
    } on FirebaseAuthException catch (error) {
      throw StateError(_authMessage(error));
    }
  }

  Future<AccountModel?> getActiveAccount() async {
    await _ensureInitialized();
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      await user.reload();
    } catch (_) {
      // Offline: lanjut memakai sesi yang tersimpan di perangkat.
    }
    final fresh = _auth.currentUser;
    if (fresh == null) return null;
    return _loadAccount(fresh);
  }

  Future<void> logout() async {
    await _ensureInitialized();
    await _auth.signOut();
  }

  Future<AccountModel> updateProfile({
    required String userId,
    required String name,
    required String email,
  }) async {
    await _ensureInitialized();
    final user = _requireUser();
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();

    try {
      await user.updateDisplayName(trimmedName);
      await _write(
        _userDoc(user.uid).set({'name': trimmedName}, SetOptions(merge: true)),
      );

      if (normalizedEmail != (user.email ?? '').toLowerCase()) {
        await user.verifyBeforeUpdateEmail(normalizedEmail);
      }
    } on FirebaseAuthException catch (error) {
      throw StateError(_authMessage(error));
    }

    return _loadAccount(user, fallbackName: trimmedName);
  }

  Future<AccountModel> updateNotificationSettings({
    required String userId,
    required bool transactionNotifications,
    required bool monthlySummaryNotifications,
  }) async {
    await _ensureInitialized();
    final user = _requireUser();
    await _write(
      _userDoc(user.uid).set({
        'transactionNotifications': transactionNotifications,
        'monthlySummaryNotifications': monthlySummaryNotifications,
      }, SetOptions(merge: true)),
    );
    return _loadAccount(user);
  }

  // =========================================================
  // TRANSAKSI PRIBADI PENGGUNA
  // =========================================================

  Future<String> insertTransaction(TransactionModel transaction) async {
    await _ensureInitialized();
    final user = _requireUser();
    final doc = _transactions(user.uid).doc();
    final values = transaction.toMap()
      ..['createdAt'] = DateTime.now().millisecondsSinceEpoch;
    await _write(doc.set(values));
    return doc.id;
  }

  Future<List<TransactionModel>> getTransactions() async {
    await _ensureInitialized();
    final user = _requireUser();
    final snapshot = await _transactions(
      user.uid,
    ).orderBy('createdAt', descending: true).get();

    return snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<int> updateTransaction(TransactionModel transaction) async {
    await _ensureInitialized();
    final transactionId = transaction.id;
    if (transactionId == null) {
      throw StateError('ID transaksi tidak ditemukan.');
    }
    final user = _requireUser();

    final values = <String, Object?>{
      'title': transaction.title.trim(),
      'amount': transaction.amount,
      'type': transaction.type,
      'category': transaction.category,
      'date': transaction.date.toIso8601String(),
      'note': transaction.note.trim(),
    };

    try {
      await _write(_transactions(user.uid).doc(transactionId).update(values));
      return 1;
    } on FirebaseException catch (error) {
      if (error.code == 'not-found') return 0;
      rethrow;
    }
  }

  Future<int> deleteTransaction(String id) async {
    await _ensureInitialized();
    final user = _requireUser();
    await _write(_transactions(user.uid).doc(id).delete());
    return 1;
  }

  // =========================================================
  // KATEGORI GLOBAL (DIBACA PENGGUNA, DIKELOLA ADMIN)
  // =========================================================

  /// Mengambil daftar kategori dari Firestore. Jika kosong atau offline,
  /// mengembalikan 5 kategori bawaan agar aplikasi tetap bisa dipakai.
  Future<List<CategoryModel>> getCategories() async {
    await _ensureInitialized();
    try {
      final snapshot = await _categories.orderBy('createdAt').get();
      if (snapshot.docs.isEmpty) {
        return List<CategoryModel>.from(kDefaultCategories);
      }
      return snapshot.docs
          .map((doc) => CategoryModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (_) {
      return List<CategoryModel>.from(kDefaultCategories);
    }
  }

  /// Khusus Admin: mengambil kategori langsung dari Firestore. Jika masih
  /// kosong, otomatis mengisi 5 kategori bawaan ke Firestore agar bisa dikelola.
  Future<List<CategoryModel>> getAdminCategories({
    bool seedIfEmpty = true,
  }) async {
    await _ensureInitialized();
    _requireUser();
    final snapshot = await _categories.orderBy('createdAt').get();
    if (snapshot.docs.isEmpty && seedIfEmpty) {
      final baseTime = DateTime.now().millisecondsSinceEpoch;
      final seeded = <CategoryModel>[];
      for (var i = 0; i < kDefaultCategories.length; i++) {
        final item = kDefaultCategories[i];
        final doc = _categories.doc();
        final created = CategoryModel(
          id: doc.id,
          name: item.name,
          iconKey: item.iconKey,
          createdAt: baseTime + i,
        );
        await _write(doc.set(created.toMap()));
        seeded.add(created);
      }
      return seeded;
    }
    return snapshot.docs
        .map((doc) => CategoryModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<CategoryModel> addCategory({
    required String name,
    required String iconKey,
  }) async {
    await _ensureInitialized();
    _requireUser();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw StateError('Nama kategori harus diisi.');
    }
    final doc = _categories.doc();
    final category = CategoryModel(
      id: doc.id,
      name: trimmed,
      iconKey: iconKey,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _write(doc.set(category.toMap()));
    return category;
  }

  Future<void> updateCategory({
    required String id,
    required String name,
    required String iconKey,
  }) async {
    await _ensureInitialized();
    _requireUser();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw StateError('Nama kategori harus diisi.');
    }
    await _write(
      _categories.doc(id).update({'name': trimmed, 'iconKey': iconKey}),
    );
  }

  Future<void> deleteCategory(String id) async {
    await _ensureInitialized();
    _requireUser();
    await _write(_categories.doc(id).delete());
  }

  // =========================================================
  // PENGUMUMAN / TIPS HEMAT (DIBACA PENGGUNA, DIKELOLA ADMIN)
  // =========================================================

  Future<List<AnnouncementModel>> getActiveAnnouncements() async {
    await _ensureInitialized();
    try {
      final snapshot = await _announcements
          .where('isActive', isEqualTo: true)
          .get();
      final items = snapshot.docs
          .map((doc) => AnnouncementModel.fromMap(doc.data(), doc.id))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      return [];
    }
  }

  Future<List<AnnouncementModel>> getAllAnnouncements() async {
    await _ensureInitialized();
    _requireUser();
    final snapshot = await _announcements
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => AnnouncementModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<AnnouncementModel> addAnnouncement({
    required String title,
    required String message,
    required String createdByName,
  }) async {
    await _ensureInitialized();
    _requireUser();
    final trimmedTitle = title.trim();
    final trimmedMessage = message.trim();
    if (trimmedTitle.isEmpty || trimmedMessage.isEmpty) {
      throw StateError('Judul dan isi pengumuman harus diisi.');
    }
    final doc = _announcements.doc();
    final item = AnnouncementModel(
      id: doc.id,
      title: trimmedTitle,
      message: trimmedMessage,
      isActive: true,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      createdByName: createdByName.trim().isEmpty
          ? 'Admin'
          : createdByName.trim(),
    );
    await _write(doc.set(item.toMap()));
    return item;
  }

  Future<void> toggleAnnouncementStatus({
    required String id,
    required bool isActive,
  }) async {
    await _ensureInitialized();
    _requireUser();
    await _write(_announcements.doc(id).update({'isActive': isActive}));
  }

  Future<void> deleteAnnouncement(String id) async {
    await _ensureInitialized();
    _requireUser();
    await _write(_announcements.doc(id).delete());
  }

  // =========================================================
  // KELOLA PENGGUNA (KHUSUS ADMIN)
  // =========================================================

  Future<List<AccountModel>> getAllUsers() async {
    await _ensureInitialized();
    _requireUser();
    final snapshot = await _users.get();
    final users = snapshot.docs
        .map((doc) => _accountFromDoc(doc.id, doc.data()))
        .toList()
      ..sort((a, b) {
        if (a.isAdmin != b.isAdmin) {
          return a.isAdmin ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return users;
  }

  Future<void> updateUserRole({
    required String targetUid,
    required String role,
  }) async {
    await _ensureInitialized();
    final current = _requireUser();
    if (current.uid == targetUid) {
      throw StateError('Admin tidak dapat mengubah role akunnya sendiri.');
    }
    final normalized = role.toLowerCase() == 'admin' ? 'admin' : 'user';
    await _write(_userDoc(targetUid).update({'role': normalized}));
  }

  Future<void> updateUserActiveStatus({
    required String targetUid,
    required bool isActive,
  }) async {
    await _ensureInitialized();
    final current = _requireUser();
    if (current.uid == targetUid) {
      throw StateError('Admin tidak dapat menonaktifkan akunnya sendiri.');
    }
    await _write(_userDoc(targetUid).update({'isActive': isActive}));
  }
}
