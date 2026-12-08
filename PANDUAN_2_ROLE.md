# HematKu — Versi 2 Role (Admin & Pengguna)

Versi ini mendukung **2 role** berbasis **Firebase Authentication** dan **Cloud Firestore** (project `hematku-2role-2026`) untuk platform **Android** dan **Web**.

## Perbedaan 2 Role

### 1. Pengguna (`role: "user"`)
- Daftar & login dengan email + kata sandi (setiap pendaftar baru otomatis mendapat role `user`).
- Mengelola transaksi pribadi (Tambah, Edit, Hapus, Filter per bulan).
- Melihat Sisa Saldo, Pemasukan, Pengeluaran, Grafik Bulanan Jan–Des, dan Rekap Kategori.
- Melihat banner **Pengumuman / Tips Hemat** dari Admin di halaman Beranda.
- Memilih kategori dari daftar **Kategori Global** yang dikelola Admin.
- Mengatur profil & notifikasi (menampilkan badge `Role: Pengguna`).

### 2. Admin (`role: "admin"`)
Saat login dengan akun ber-role `admin`, aplikasi otomatis masuk ke **Panel Admin HematKu** yang memiliki 4 tab:
1. **Ringkasan:** Statistik total pengguna, jumlah akun aktif/nonaktif, jumlah kategori global, dan jumlah pengumuman aktif.
2. **Pengguna:** Melihat semua akun terdaftar, mencari/memfilter pengguna, **mengaktifkan/menonaktifkan akun** (akun nonaktif otomatis ditolak saat login), serta **mengubah role** pengguna lain (`Admin` ↔ `Pengguna`).
3. **Kategori:** Tambah, edit, dan hapus **Kategori Transaksi Global** (nama + ikon) yang langsung muncul di halaman Tambah/Edit Transaksi seluruh pengguna.
4. **Info & Akun:** Membuat, mengaktifkan/menonaktifkan, dan menghapus **Pengumuman / Tips Hemat** yang tampil di Beranda pengguna, serta profil & keluar akun Admin.

> **Privasi Terjaga:** Sesuai `firestore.rules`, Admin **tidak dapat** membaca maupun mengubah catatan transaksi pribadi milik pengguna lain (`users/{uid}/transactions` tetap khusus pemilik akun).

## Cara Membuat Akun Admin Pertama (Sekali Saja)

Demi keamanan (mencegah pengguna biasa mengangkat dirinya sendiri jadi Admin dari aplikasi), akun Admin pertama ditetapkan sekali melalui Firebase Console:

1. Jalankan aplikasi lalu **Daftar** akun baru seperti biasa (misal `admin@hematku.com`).
2. Buka [Firebase Console → Firestore Database](https://console.firebase.google.com/project/hematku-2role-2026/firestore) → koleksi **`users`** → pilih dokumen akun tersebut.
3. Ubah nilai field **`role`** dari `"user"` menjadi **`"admin"`** → simpan.
4. Keluar lalu login kembali di aplikasi → otomatis masuk ke **Panel Admin HematKu**.
5. Selanjutnya, Admin bisa mengangkat akun lain menjadi Admin langsung dari menu **Pengguna** di dalam aplikasi!

## Cara Menjalankan di VS Code / Android Studio

1. Ekstrak folder `hematku_2role`.
2. Jalankan `flutter pub get` (sekali di komputer baru).
3. Jalankan di **VS Code** (`F5` / `flutter run -d chrome` / `flutter run`) atau buka folder root di **Android Studio** lalu klik **Run (▶)**.
