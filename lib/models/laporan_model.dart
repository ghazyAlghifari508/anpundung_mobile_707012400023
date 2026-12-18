import 'bukti_model.dart';
import 'kategori_model.dart';

/// Model Laporan Pungli dengan relasi Kategori dan daftar Bukti lampiran.
class LaporanModel {
  final int kodeLaporan;
  final String judul;
  final String tanggal;
  final String alamat;
  final String deskripsi;
  final int idKategori;
  final int userId;
  final String statusTindakan;
  final KategoriModel? kategori;
  final List<BuktiModel> buktiList;
  final String? createdAt;
  final String? updatedAt;

  const LaporanModel({
    required this.kodeLaporan,
    required this.judul,
    required this.tanggal,
    required this.alamat,
    required this.deskripsi,
    required this.idKategori,
    required this.userId,
    required this.statusTindakan,
    this.kategori,
    this.buktiList = const [],
    this.createdAt,
    this.updatedAt,
  });

  String get namaKategori => kategori?.namaKategori.isNotEmpty == true
      ? kategori!.namaKategori
      : 'Lainnya';

  bool get canEdit => statusTindakan.toLowerCase() == 'pending';

  factory LaporanModel.fromJson(Map<String, dynamic> json) {
    final kategoriJson = json['kategori'];
    final buktiRaw = json['bukti'];

    return LaporanModel(
      kodeLaporan: _parseInt(json['kode_laporan'] ?? json['id']),
      judul: (json['judul'] ?? '').toString(),
      tanggal: (json['tanggal'] ?? '').toString(),
      alamat: (json['alamat'] ?? '').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      idKategori: _parseInt(json['id_kategori']),
      userId: _parseInt(json['user_id']),
      statusTindakan: (json['status_tindakan'] ?? 'Pending').toString(),
      kategori: kategoriJson is Map<String, dynamic>
          ? KategoriModel.fromJson(kategoriJson)
          : null,
      buktiList: buktiRaw is List
          ? buktiRaw
                .whereType<Map<String, dynamic>>()
                .map(BuktiModel.fromJson)
                .toList()
          : const [],
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
