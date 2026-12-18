import 'dart:convert';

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

  Map<String, dynamic> toMap() {
    return {
      'kode_laporan': kodeLaporan,
      'judul': judul,
      'tanggal': tanggal,
      'alamat': alamat,
      'deskripsi': deskripsi,
      'id_kategori': idKategori,
      'user_id': userId,
      'status_tindakan': statusTindakan,
      'nama_kategori': kategori?.namaKategori,
      'bukti_json': jsonEncode(buktiList.map((b) => b.toJson()).toList()),
      'created_at': createdAt,
      'updated_at': updatedAt,
      'synced_at': DateTime.now().toIso8601String(),
    };
  }

  factory LaporanModel.fromMap(Map<String, dynamic> map) {
    final namaKat = map['nama_kategori'] as String?;
    final rawBukti = map['bukti_json'] as String?;
    List<BuktiModel> decodedBukti = const [];
    if (rawBukti != null && rawBukti.isNotEmpty) {
      final list = jsonDecode(rawBukti);
      if (list is List) {
        decodedBukti = list
            .whereType<Map<String, dynamic>>()
            .map(BuktiModel.fromJson)
            .toList();
      }
    }

    return LaporanModel(
      kodeLaporan: map['kode_laporan'] as int,
      judul: map['judul'] as String,
      tanggal: map['tanggal'] as String,
      alamat: map['alamat'] as String,
      deskripsi: map['deskripsi'] as String,
      idKategori: map['id_kategori'] as int,
      userId: map['user_id'] as int,
      statusTindakan: map['status_tindakan'] as String,
      kategori: namaKat == null
          ? null
          : KategoriModel(
              id: map['id_kategori'] as int,
              namaKategori: namaKat,
            ),
      buktiList: decodedBukti,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
