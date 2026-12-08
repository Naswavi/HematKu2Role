# HematKu + Firebase

HematKu sekarang memakai **Firebase Authentication** (login) dan
**Cloud Firestore** (transaksi + profil). Data otomatis tersinkron antar
perangkat untuk akun yang sama dan tetap bisa dibuka saat offline.

## Langkah setup (sekali saja)

1. Buka https://console.firebase.google.com -> **Add project**.
2. Di proyek itu: **Build -> Authentication -> Get started -> Sign-in method**
   -> aktifkan **Email/Password**.
3. **Build -> Firestore Database -> Create database** (pilih lokasi terdekat,
   mis. `asia-southeast2` Jakarta).
4. Tab **Rules** di Firestore: salin isi file `firestore.rules` -> **Publish**.
5. **Project settings (ikon roda gigi) -> Your apps -> Android**
   - Package name: `com.company.hematku`
   - Unduh **google-services.json**
   - Taruh di `android/app/google-services.json`
6. Jalankan:

   ```
   flutter pub get
   flutter build apk --release
   ```

   APK ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Struktur data Firestore

```
users/{uid}                       name, email, transactionNotifications,
                                  monthlySummaryNotifications
users/{uid}/transactions/{id}     title, amount, type, category, date,
                                  note, createdAt
```

## Catatan

- Data lama di SQLite **tidak otomatis dipindah** ke Firebase.
- Ubah email: Firebase mengirim tautan verifikasi ke email baru; email login
  baru berlaku setelah tautan diklik.
- Untuk APK rilis di Play Store, tambahkan sidik jari SHA-1/SHA-256 di
  Project settings dan gunakan keystore sendiri (bukan debug key).
