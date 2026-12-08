# HematKu - cara membuat APK

Proyek ini sudah tersambung ke Firebase (file `android/app/google-services.json`
sudah ada). Kamu tidak perlu membuat proyek Firebase sendiri.

## Yang dibutuhkan
- Flutter SDK (https://docs.flutter.dev/get-started/install)
- Android Studio / Android SDK + JDK 17

## Langkah
1. Ekstrak ZIP ini.
2. Buka terminal di folder proyek (yang ada `pubspec.yaml`).
3. Jalankan:

       flutter pub get
       flutter build apk --release

4. APK ada di `build/app/outputs/flutter-apk/app-release.apk`.
   Kirim ke HP lalu pasang (izinkan "install dari sumber tidak dikenal").

Buka di Android Studio juga bisa: Build -> Build APK.

## Catatan
- Setiap orang daftar dengan akunnya sendiri; data tiap akun terpisah.
- Pakai akun yang sama di dua HP untuk melihat data yang sama.
- Jangan unggah folder ini ke GitHub publik (ada google-services.json).
