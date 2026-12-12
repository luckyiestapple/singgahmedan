# SinggahMedan (App 2 — Mobile Flutter)

Aplikasi mobile berbasis **Flutter (Dart)** yang berperan sebagai **Aplikasi Client ke-2** dalam arsitektur Client-Server **SinggahMedan**. Aplikasi ini terhubung ke **Web API** yang sama dengan **App 1 (Web)** untuk mengelola data **penginapan/hotel** di Kota Medan yang terintegrasi dengan **API Kuliner**, serta mendukung fitur ulasan dan tanya jawab (**QnA**).

---

## Fitur Utama

- **Autentikasi & Pengaturan Server API**
  - Login (`login_screen.dart`) dan Register (`register_screen.dart`) menggunakan endpoint autentikasi yang sama dengan App 1 (Web).
  - Pengaturan **Base URL Server API** langsung dari halaman login untuk memudahkan koneksi ke server API terpisah.
  - Penyimpanan Bearer Token secara persisten menggunakan `shared_preferences` (`auth_session.dart`).
- **Dashboard Admin (`admin_dashboard_screen.dart`)**
  - Ringkasan statistik: Total Hotel, QnA Belum Dijawab, Ulasan Pengunjung, Pengguna Terdaftar, dan Data Kuliner.
  - Manajemen data Penginapan/Hotel (lihat, tambah, update, hapus), moderasi Ulasan, pengelolaan QnA (balas & hapus), manajemen peran Pengguna, dan sinkronisasi data Kuliner.
- **Dashboard Pengguna (`user_dashboard_screen.dart`)**
  - Menjelajahi daftar penginapan/hotel dan kuliner, melihat detail, serta mengelola QnA dan notifikasi balasan QnA.
- **CRUD Penginapan & Integrasi API Kuliner**
  - **Daftar Penginapan (`penginapan_list_screen.dart`)**: Menampilkan data dari App 1 (Web) maupun App 2 (Flutter) dengan pencarian, filter status, dan *pull-to-refresh*.
  - **Detail Penginapan (`penginapan_detail_screen.dart`) & Kuliner (`kuliner_detail_screen.dart`)**: Informasi lengkap penginapan beserta kuliner terintegrasi.
  - **Form Tambah & Update (`penginapan_form_screen.dart`)**: Mendukung penambahan data baru dan pembaruan data yang dibuat dari App 1 (Web) agar langsung tersinkronisasi.
- **Penanganan Error & Konkurensi (`api_exception.dart`, `api_service.dart`)**
  - Penanganan HTTP `401` (sesi berakhir/token tidak valid), `403` (akses ditolak berdasarkan role), `422` (validasi input per field), dan `409` (konflik update data).

---

## Struktur Proyek (`lib/`)

```text
lib/
├── config/
│   └── api_config.dart              # Konfigurasi default Base URL & endpoint API
├── models/
│   ├── api_exception.dart           # Model error HTTP & validasi 422
│   ├── kuliner_model.dart           # Model data Kuliner
│   ├── penginapan_model.dart        # Model data Penginapan
│   └── user_model.dart              # Model data Pengguna
├── screens/
│   ├── admin_dashboard_screen.dart  # Dashboard Admin
│   ├── kuliner_detail_screen.dart   # Detail Kuliner
│   ├── login_screen.dart            # Halaman Login & pengaturan Base URL
│   ├── penginapan_detail_screen.dart# Detail Penginapan
│   ├── penginapan_form_screen.dart  # Form Tambah & Update Penginapan
│   ├── penginapan_list_screen.dart  # Daftar Penginapan
│   ├── register_screen.dart         # Halaman Registrasi
│   └── user_dashboard_screen.dart   # Dashboard Pengguna
├── services/
│   ├── api_service.dart             # Client HTTP terpusat ke Web API
│   └── auth_session.dart            # Manajemen sesi & token (SharedPreferences)
├── utils/
│   └── formatters.dart              # Helper format Rupiah & tanggal
└── main.dart                        # Entry point aplikasi
```

---

## Persyaratan Sistem

- Flutter SDK (Dart `^3.14.0`)
- Koneksi ke server **Web API SinggahMedan** yang sedang berjalan
- Package utama (`pubspec.yaml`):
  - `http: ^1.2.2`
  - `shared_preferences: ^2.3.3`
  - `material_ui: ^1.1.0`

---

## Cara Menjalankan Proyek

1. **Clone repository**
   ```bash
   git clone <url-repository-github-anda>
   cd singgahmedan
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Konfigurasi Base URL API (Opsional)**
   - Ubah `defaultBaseUrl` di `lib/config/api_config.dart`, **atau**
   - Atur langsung melalui menu **"Atur URL Server API"** pada halaman Login saat aplikasi dijalankan.

4. **Jalankan aplikasi**
   ```bash
   flutter run
   ```

5. **Build APK Release**
   ```bash
   flutter build apk --release
   ```
   File APK hasil build tersedia di `build/app/outputs/flutter-apk/app-release.apk`.
