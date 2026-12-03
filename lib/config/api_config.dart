/// Konfigurasi endpoint API untuk App 2 (Mobile Flutter - SinggahMedan).
///
/// Sesuai Form Evaluasi (Checklist Demo Teknis):
/// Database & API berjalan di server terpisah dari aplikasi client.
/// - Emulator Android ke host lokal: http://10.0.2.2:8000/api/v1
/// - Perangkat fisik / server LAN: `http://<IP-SERVER>:8000/api/v1`
class ApiConfig {
  ApiConfig._();

  static const String defaultBaseUrl =
      'https://snooze-study-gravy.ngrok-free.dev/api/v1';

  static const Duration requestTimeout = Duration(seconds: 20);

  static const String loginEndpoint = '/auth/login';
  static const String registerEndpoint = '/auth/register';
  static const String lupaSandiEndpoint = '/auth/lupa-sandi';
  static const String logoutEndpoint = '/auth/logout';
  static const String profileEndpoint = '/auth/me';
  static const String penginapanEndpoint = '/hotels';
  static const String kecamatanEndpoint = '/kecamatan';
  static const String kulinerEndpoint = '/kuliner';
  static const String reviewsEndpoint = '/reviews';
  static const String userDashboardEndpoint = '/akun/dashboard';
  static const String userProfileEndpoint = '/akun/profile';
  static const String favoritEndpoint = '/favorit';
  static const String tanyaEndpoint = '/tanya';
  static const String notifikasiEndpoint = '/notifikasi';
}
