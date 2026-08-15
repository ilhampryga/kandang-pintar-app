import '../models/monitoring_data.dart';

/// Service mock — dipertahankan sebagai fallback/testing.
/// Data realtime sebenarnya berasal dari FirebaseService.
class MockMonitoringService {
  MonitoringData getCurrentData() {
    return MonitoringData(
      suhu: 29.5,
      kelembapan: 68,
      amonia: 18,
      kapasitasTandon: 75,
      apiAman: true,
      fireStatus: 'Aman',
      kipasMenyala: true,
      kecepatanKipas: 'Cepat',
      fanSpeedRpm: 72,
      lampuMenyala: true,
      timestamp: DateTime.now(),
      batteryVoltage: 11.5,
      batteryCurrent: -10.5,
      solarCurrent: 120.0,
      solarVoltage: 14.2,
    );
  }

  SensorHistory getHistoryData() {
    return const SensorHistory(
      labels: ['08.00', '12.00', '17.00'],
      suhuHistory: [27.2, 30.8, 29.6],
      kelembapanHistory: [74.0, 68.0, 70.0],
      amoniaHistory: [9.0, 15.0, 12.0],
    );
  }
}

