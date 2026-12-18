/// Konfigurasi URL dan endpoint REST API Anpundung.
class ApiConfig {
  /// Host backend untuk Android Emulator (10.0.2.2 mengarah ke localhost host).
  static const String host = 'http://10.0.2.2:8000';
  static const String baseUrl = '$host/api';

  // Auth & Profile
  static const String login = '$baseUrl/login';
  static const String register = '$baseUrl/register';
  static const String logout = '$baseUrl/logout';
  static const String profile = '$baseUrl/profile';

  // Dashboard, Berita, Kontak
  static const String dashboard = '$baseUrl/dashboard';
  static const String berita = '$baseUrl/berita';
  static const String kontak = '$baseUrl/kontak';

  // Relasi Kategori - Laporan - Bukti
  static const String kategori = '$baseUrl/kategori';
  static const String laporan = '$baseUrl/laporan';
  static const String bukti = '$baseUrl/bukti';

  static const Duration timeout = Duration(seconds: 20);

  /// Menormalisasi URL media (bukti / gambar berita) agar selalu dapat diakses dari emulator.
  static String? resolveMediaUrl(String? rawUrl, [String? fallbackPath]) {
    final candidate = (rawUrl != null && rawUrl.trim().isNotEmpty)
        ? rawUrl.trim()
        : (fallbackPath != null && fallbackPath.trim().isNotEmpty
              ? '$host/storage/${fallbackPath.trim()}'
              : null);

    if (candidate == null || candidate.isEmpty) return null;

    if (!candidate.startsWith('http://') && !candidate.startsWith('https://')) {
      final clean = candidate.startsWith('/') ? candidate.substring(1) : candidate;
      return clean.startsWith('storage/') ? '$host/$clean' : '$host/storage/$clean';
    }

    final parsed = Uri.tryParse(candidate);
    if (parsed == null) return candidate;

    if (parsed.host == '127.0.0.1' || parsed.host == 'localhost') {
      final hostUri = Uri.parse(host);
      return parsed
          .replace(
            scheme: hostUri.scheme,
            host: hostUri.host,
            port: hostUri.port,
          )
          .toString();
    }

    return candidate;
  }
}
