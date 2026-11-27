/// Konfigurasi endpoint API untuk App 2 (Mobile Flutter - SinggahMedan).
///
/// Sesuai Form Evaluasi (Checklist Demo Teknis):
/// Database & API berjalan di server terpisah dari aplikasi client.
/// - Emulator Android ke host lokal: http://10.0.2.2:8000/api/v1
/// - Perangkat fisik / server LAN: http://<IP-SERVER>:8000/api/v1
class ApiConfig {
  ApiConfig._();

  static const String defaultBaseUrl = 'http://10.0.2.2:8000/api/v1';
  static const Duration requestTimeout = Duration(seconds: 15);

  static const String loginEndpoint = '/login';
  static const String logoutEndpoint = '/logout';
  static const String profileEndpoint = '/me';
  static const String penginapanEndpoint = '/penginapan';
  static const String kulinerEndpoint = '/kuliner';
}
