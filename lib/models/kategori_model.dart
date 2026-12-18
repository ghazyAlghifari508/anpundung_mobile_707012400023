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

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
