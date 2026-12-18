import '../config/api_config.dart';

/// Model Bukti Laporan (gambar/video) yang berelasi belongsTo Laporan.
class BuktiModel {
  final int kodeBukti;
  final int kodeLaporan;
  final String jenis;
  final String pathFile;
  final String? fileUrl;
  final String? deskripsi;
  final String? laporanJudul;
  final String? createdAt;

  const BuktiModel({
    required this.kodeBukti,
    required this.kodeLaporan,
    required this.jenis,
    required this.pathFile,
    this.fileUrl,
    this.deskripsi,
    this.laporanJudul,
    this.createdAt,
  });

  bool get isImage =>
      jenis.toLowerCase() == 'gambar' ||
      pathFile.toLowerCase().endsWith('.jpg') ||
      pathFile.toLowerCase().endsWith('.jpeg') ||
      pathFile.toLowerCase().endsWith('.png');

  String? get resolvedFileUrl => ApiConfig.resolveMediaUrl(fileUrl, pathFile);

  factory BuktiModel.fromJson(Map<String, dynamic> json) {
    final nestedLaporan = json['laporan'];
    return BuktiModel(
      kodeBukti: _parseInt(json['kode_bukti'] ?? json['id']),
      kodeLaporan: _parseInt(json['kode_laporan']),
      jenis: (json['jenis'] ?? 'Gambar').toString(),
      pathFile: (json['path_file'] ?? '').toString(),
      fileUrl: json['file_url']?.toString(),
      deskripsi: json['deskripsi']?.toString(),
      laporanJudul: nestedLaporan is Map<String, dynamic>
          ? nestedLaporan['judul']?.toString()
          : json['laporan_judul']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'kode_bukti': kodeBukti,
      'kode_laporan': kodeLaporan,
      'jenis': jenis,
      'path_file': pathFile,
      'file_url': fileUrl,
      'deskripsi': deskripsi,
      'laporan_judul': laporanJudul,
      'created_at': createdAt,
      'synced_at': DateTime.now().toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() => {
    'kode_bukti': kodeBukti,
    'kode_laporan': kodeLaporan,
    'jenis': jenis,
    'path_file': pathFile,
    'file_url': fileUrl,
    'deskripsi': deskripsi,
    'laporan_judul': laporanJudul,
    'created_at': createdAt,
  };

  factory BuktiModel.fromMap(Map<String, dynamic> map) {
    return BuktiModel(
      kodeBukti: map['kode_bukti'] as int,
      kodeLaporan: map['kode_laporan'] as int,
      jenis: map['jenis'] as String,
      pathFile: map['path_file'] as String,
      fileUrl: map['file_url'] as String?,
      deskripsi: map['deskripsi'] as String?,
      laporanJudul: map['laporan_judul'] as String?,
      createdAt: map['created_at'] as String?,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
