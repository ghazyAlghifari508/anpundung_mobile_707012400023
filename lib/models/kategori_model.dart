/// Model Kategori Pungli yang berelasi one-to-many dengan Laporan.
class KategoriModel {
  final int id;
  final String namaKategori;
  final String? deskripsi;
  final int laporanCount;

  const KategoriModel({
    required this.id,
    required this.namaKategori,
    this.deskripsi,
    this.laporanCount = 0,
  });

  factory KategoriModel.fromJson(Map<String, dynamic> json) {
    return KategoriModel(
      id: _parseInt(json['id']),
      namaKategori:
          (json['nama_kategori'] ?? json['nama'] ?? json['name'] ?? '')
              .toString(),
      deskripsi: json['deskripsi']?.toString(),
      laporanCount: _parseInt(json['laporan_count']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_kategori': namaKategori,
      'deskripsi': deskripsi,
      'laporan_count': laporanCount,
      'synced_at': DateTime.now().toIso8601String(),
    };
  }

  factory KategoriModel.fromMap(Map<String, dynamic> map) {
    return KategoriModel(
      id: map['id'] as int,
      namaKategori: map['nama_kategori'] as String,
      deskripsi: map['deskripsi'] as String?,
      laporanCount: (map['laporan_count'] as int?) ?? 0,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
