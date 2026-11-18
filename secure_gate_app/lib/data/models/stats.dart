class SocietyStats {
  final int todayCount;
  final int activeCount;
  final int totalCount;
  final int alertCount;

  const SocietyStats({
    this.todayCount = 0,
    this.activeCount = 0,
    this.totalCount = 0,
    this.alertCount = 0,
  });

  factory SocietyStats.fromJson(Map<String, dynamic> json) {
    int parse(dynamic v) {
      if (v is int) return v;
      return int.tryParse(v?.toString() ?? '') ?? 0;
    }

    return SocietyStats(
      todayCount: parse(json['today_count']),
      activeCount: parse(json['active_count']),
      totalCount: parse(json['total_count']),
      alertCount: parse(json['alert_count']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'today_count': todayCount,
      'active_count': activeCount,
      'total_count': totalCount,
      'alert_count': alertCount,
    };
  }
}
