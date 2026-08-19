class MonitoringData {
  final double suhu;
  final double kelembapan;
  final double amonia;
  final double kapasitasTandon;
  final bool apiAman;
  final String fireStatus;
  final bool kipasMenyala;
  final String kecepatanKipas;
  final int fanSpeedRpm;
  final bool lampuMenyala;
  final DateTime timestamp;
  final double batteryVoltage;
  final double batteryCurrent;
  final double solarCurrent;
  final double solarVoltage;

  const MonitoringData({
    required this.suhu,
    required this.kelembapan,
    required this.amonia,
    required this.kapasitasTandon,
    required this.apiAman,
    required this.fireStatus,
    required this.kipasMenyala,
    required this.kecepatanKipas,
    required this.fanSpeedRpm,
    required this.lampuMenyala,
    required this.timestamp,
    required this.batteryVoltage,
    required this.batteryCurrent,
    required this.solarCurrent,
    required this.solarVoltage,
  });

      factory MonitoringData.empty() => MonitoringData(
        suhu: 0, kelembapan: 0, amonia: 0, kapasitasTandon: 0,
        apiAman: true, fireStatus: 'Aman', kipasMenyala: false,
        kecepatanKipas: '-', fanSpeedRpm: 0, lampuMenyala: false, timestamp: DateTime.now(),
        batteryVoltage: 0, batteryCurrent: 0, solarCurrent: 0, solarVoltage: 0,
      );
}

class SensorHistory {
  final List<double> suhuHistory;
  final List<double> kelembapanHistory;
  final List<double> amoniaHistory;
  final List<double> tandonHistory;
  final List<bool> apiHistory;
  final List<String> apiStatusHistory;
  final List<double> fanSpeedHistory;
  final List<String> fanStatusHistory;
  final List<String> labels;

  final List<double> solarCurrentHistory;
  final List<bool> lampStatusHistory;

  const SensorHistory({
    required this.suhuHistory,
    required this.kelembapanHistory,
    required this.amoniaHistory,
    required this.labels,
    this.tandonHistory = const [],
    this.apiHistory = const [],
    this.apiStatusHistory = const [],
    this.fanSpeedHistory = const [],
    this.fanStatusHistory = const [],
    this.solarCurrentHistory = const [],
    this.lampStatusHistory = const [],
  });

  factory SensorHistory.empty() => const SensorHistory(
        suhuHistory: [0, 0], kelembapanHistory: [0, 0],
        amoniaHistory: [0, 0], labels: ['-', '-'],
      );

  double get suhuMin => suhuHistory.isEmpty ? 0 : suhuHistory.reduce((a, b) => a < b ? a : b);
  double get suhuMax => suhuHistory.isEmpty ? 0 : suhuHistory.reduce((a, b) => a > b ? a : b);
  double get suhuLatest => suhuHistory.isEmpty ? 0 : suhuHistory.last;
}

class AppConfig {
  final double tinggiTandon;
  final double batasPeringatanTandon;
  final bool amoniaNotif;
  final bool tandonNotif;
  final bool apiNotif;
  final bool suhuNotif;
  final DateTime? timestamp;

  const AppConfig({
    required this.tinggiTandon,
    required this.batasPeringatanTandon,
    required this.amoniaNotif,
    required this.tandonNotif,
    required this.apiNotif,
    required this.suhuNotif,
    this.timestamp,
  });

  factory AppConfig.defaults() =>
      const AppConfig(tinggiTandon: 50, batasPeringatanTandon: 30, amoniaNotif: true, tandonNotif: true, apiNotif: true, suhuNotif: true);

  AppConfig copyWith({double? tinggiTandon, double? batasPeringatanTandon, bool? amoniaNotif, bool? tandonNotif, bool? apiNotif, bool? suhuNotif}) =>
      AppConfig(
        tinggiTandon: tinggiTandon ?? this.tinggiTandon,
        batasPeringatanTandon: batasPeringatanTandon ?? this.batasPeringatanTandon,
        amoniaNotif: amoniaNotif ?? this.amoniaNotif,
        tandonNotif: tandonNotif ?? this.tandonNotif,
        apiNotif: apiNotif ?? this.apiNotif,
        suhuNotif: suhuNotif ?? this.suhuNotif,
        timestamp: timestamp,
      );
}
