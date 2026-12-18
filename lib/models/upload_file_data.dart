import 'dart:typed_data';

/// Payload file bukti lokal yang siap diunggah lewat MultipartRequest.
class UploadFileData {
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'mp4'];
  static const int maxBytes = 5 * 1024 * 1024; // 5 MB sesuai validasi Laravel

  final String name;
  final Uint8List bytes;
  final int sizeBytes;
  final String extension;

  const UploadFileData({
    required this.name,
    required this.bytes,
    required this.sizeBytes,
    required this.extension,
  });

  String get jenis => extension.toLowerCase() == 'mp4' ? 'Video' : 'Gambar';

  bool get isImage =>
      extension.toLowerCase() == 'jpg' ||
      extension.toLowerCase() == 'jpeg' ||
      extension.toLowerCase() == 'png';

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  /// Validasi ekstensi dan ukuran sebelum dikirim ke API.
  static String? validate({required String name, required int sizeBytes}) {
    final ext = extractExtension(name);
    if (!allowedExtensions.contains(ext)) {
      return 'Format "$ext" tidak didukung. Gunakan jpg, jpeg, png, atau mp4.';
    }
    if (sizeBytes <= 0) {
      return 'File tidak valid atau kosong.';
    }
    if (sizeBytes > maxBytes) {
      return 'Ukuran file melebihi batas maksimal 5 MB.';
    }
    return null;
  }

  static String extractExtension(String filename) {
    final dot = filename.lastIndexOf('.');
    if (dot < 0 || dot == filename.length - 1) return '';
    return filename.substring(dot + 1).toLowerCase();
  }
}
