/// Model statistik ringkas dashboard pelaporan pungli Bandung.
class DashboardStats {
  final int totalLaporan;
  final int statusPending;
  final int statusProses;
  final int statusSelesai;

  const DashboardStats({
    required this.totalLaporan,
    required this.statusPending,
    required this.statusProses,
    required this.statusSelesai,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalLaporan: _parseInt(json['total_laporan']),
      statusPending: _parseInt(json['status_pending']),
      statusProses: _parseInt(json['status_proses']),
      statusSelesai: _parseInt(json['status_selesai']),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
