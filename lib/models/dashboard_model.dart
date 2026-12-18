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

  Map<String, dynamic> toMap() {
    return {
      'id': 1,
      'total_laporan': totalLaporan,
      'status_pending': statusPending,
      'status_proses': statusProses,
      'status_selesai': statusSelesai,
      'synced_at': DateTime.now().toIso8601String(),
    };
  }

  factory DashboardStats.fromMap(Map<String, dynamic> map) {
    return DashboardStats(
      totalLaporan: (map['total_laporan'] as int?) ?? 0,
      statusPending: (map['status_pending'] as int?) ?? 0,
      statusProses: (map['status_proses'] as int?) ?? 0,
      statusSelesai: (map['status_selesai'] as int?) ?? 0,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
