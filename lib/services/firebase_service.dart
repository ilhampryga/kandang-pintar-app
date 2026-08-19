import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart' show DateTimeRange;
import '../models/monitoring_data.dart';

class FirebaseService {
  static final FirebaseDatabase _db = FirebaseDatabase.instance;

  static DatabaseReference get sensorLatestRef => _db.ref('sensor_data/latest');
  static DatabaseReference get fuzzyLatestRef  => _db.ref('fuzzy_result/latest');
  static DatabaseReference get actuatorRef     => _db.ref('actuator');
  static DatabaseReference get configRef       => _db.ref('config');

  static DatabaseReference _sensorDailyLog(String d) => _db.ref('sensor_data/daily_log/$d');
  static DatabaseReference _sensorHistory(String d)  => _db.ref('sensor_data/history/$d');
  static DatabaseReference _fuzzyDailyLog(String d)  => _db.ref('fuzzy_result/daily_log/$d');
  static DatabaseReference _fuzzyHistory(String d)   => _db.ref('fuzzy_result/history/$d');

  // ─── Helpers ───────────────────────────────────────────────────────────────
  static double _d(dynamic v) {
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }

  static String _dateStr(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2,'0')}-${dt.day.toString().padLeft(2,'0')}';

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static List<String> _datesInRange(DateTime start, DateTime end) {
    final dates = <String>[];
    var cur = DateTime(start.year, start.month, start.day);
    final last = DateTime(end.year, end.month, end.day);
    while (!cur.isAfter(last)) {
      dates.add(_dateStr(cur));
      cur = cur.add(const Duration(days: 1));
    }
    return dates;
  }

  // ─── Dashboard realtime ────────────────────────────────────────────────────
  static MonitoringData parseLatest(
    Map<dynamic, dynamic>? sensor,
    Map<dynamic, dynamic>? actuator,
  ) {
    final s = sensor ?? {};
    final a = actuator ?? {};
    final fanSpeed = _d(a['fan_speed']).toInt();
    final fanStatus = a['fan_status'] == true;
    final lampuStatus = a['lamp_status'] == true || a['lampu_status'] == true;
    return MonitoringData(
      suhu: _d(s['temperature']),
      kelembapan: _d(s['humidity']),
      amonia: _d(s['amoniac']),
      kapasitasTandon: _d(s['water_level']),
      apiAman: s['fire_sensor'] == false,
      fireStatus: s['fire_status']?.toString() ?? 'Aman',
      kipasMenyala: fanStatus,
      kecepatanKipas: _capitalize(a['fan_speed_status']?.toString() ?? '-'),
      fanSpeedRpm: fanSpeed,
      lampuMenyala: lampuStatus,
      timestamp: DateTime.tryParse(s['timestamp']?.toString() ?? '') ?? DateTime.now(),
      batteryVoltage: _d(s['battery_voltage_v']).abs(),
      batteryCurrent: _d(s['battery_current_ma']).abs(),
      solarCurrent: _d(s['solar_current_ma']).abs(),
      solarVoltage: _d(s['solar_voltage_v']).abs(),
    );
  }

  // ─── Daily Log Cleanup ─────────────────────────────────────────────────────
  static Future<void> moveOldDailyLogsToHistory() async {
    final today = _dateStr(DateTime.now());

    Future<void> processNode(String path) async {
      final logRef = _db.ref('$path/daily_log');
      final snap = await logRef.get();
      if (snap.exists && snap.value != null) {
        final data = Map<String, dynamic>.from(snap.value as Map);
        for (final dateKey in data.keys) {
          if (dateKey != today) {
            await _db.ref('$path/history/$dateKey').update(Map<String, dynamic>.from(data[dateKey] as Map));
            await logRef.child(dateKey).remove();
          }
        }
      }
    }

    await processNode('sensor_data');
    await processNode('fuzzy_result');
  }

  // ─── Chart data ───────────────────────────────────────────────────────────
  Future<SensorHistory> getChartData({DateTimeRange? range}) async {
    await moveOldDailyLogsToHistory();
    final List<String> dates;
    final bool useHistory;
    if (range == null) {
      dates = [_dateStr(DateTime.now())];
      useHistory = false;
    } else {
      dates = _datesInRange(range.start, range.end);
      useHistory = true;
    }
    return _fetchDates(dates, useHistory: useHistory);
  }

  Future<SensorHistory> _fetchDates(List<String> dates, {required bool useHistory}) async {
    final suhu = <double>[];
    final kelembapan = <double>[];
    final amonia = <double>[];
    final tandon = <double>[];
    final apiH = <bool>[];
    final apiStatus = <String>[];
    final fanSpeed = <double>[];
    final fanStatus = <String>[];
    final labels = <String>[];
    final solarC = <double>[];
    final lampS = <bool>[];

    for (final date in dates) {
      final sensorRef = useHistory ? _sensorHistory(date) : _sensorDailyLog(date);
      final fuzzyRef  = useHistory ? _fuzzyHistory(date)  : _fuzzyDailyLog(date);

      final sSnap = await sensorRef.get();
      final fSnap = await fuzzyRef.get();

      // Parse sensor data
      if (sSnap.exists && sSnap.value != null) {
        final raw = Map<String, dynamic>.from(sSnap.value as Map);
        final sorted = raw.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
        for (final entry in sorted) {
          final d = Map<String, dynamic>.from(entry.value as Map);
          suhu.add(_d(d['temperature']));
          kelembapan.add(_d(d['humidity']));
          amonia.add(_d(d['amoniac']));
          tandon.add(_d(d['water_level']));
          apiH.add(d['fire_sensor'] == true);
          apiStatus.add(d['fire_status']?.toString() ?? 'Aman');
          solarC.add(_d(d['solar_current_ma']).abs());
          final ts = DateTime.tryParse(d['timestamp']?.toString() ?? '');
          labels.add(ts != null
              ? '${ts.hour.toString().padLeft(2,'0')}.${ts.minute.toString().padLeft(2,'0')}'
              : entry.key);
        }
      }

      // Parse fuzzy data (fan speed)
      if (fSnap.exists && fSnap.value != null) {
        final raw = Map<String, dynamic>.from(fSnap.value as Map);
        final sorted = raw.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
        for (final entry in sorted) {
          final d = Map<String, dynamic>.from(entry.value as Map);
          fanSpeed.add(_d(d['fan_speed']));
          fanStatus.add(_capitalize(d['fan_speed_status']?.toString() ?? '-'));
          lampS.add(d['lamp_status'] == true || d['lampu_status'] == true);
        }
      }
    }

    if (suhu.isEmpty) return SensorHistory.empty();

    return SensorHistory(
      suhuHistory: suhu,
      kelembapanHistory: kelembapan,
      amoniaHistory: amonia,
      tandonHistory: tandon,
      apiHistory: apiH,
      apiStatusHistory: apiStatus,
      fanSpeedHistory: fanSpeed,
      fanStatusHistory: fanStatus,
      solarCurrentHistory: solarC,
      lampStatusHistory: lampS,
      labels: labels,
    );
  }

  // ─── Config ────────────────────────────────────────────────────────────────
  Future<AppConfig> getConfig() async {
    final snap = await configRef.get();
    if (!snap.exists || snap.value == null) return AppConfig.defaults();
    final d = Map<String, dynamic>.from(snap.value as Map);
    return AppConfig(
      tinggiTandon: _d(d['water_tank_height']),
      batasPeringatanTandon: d['water_level_limit'] != null ? _d(d['water_level_limit']) : 30,
      amoniaNotif: d['amoniac_notification'] != false, // default true
      tandonNotif: d['water_level_notifivation'] != false, // default true
      apiNotif: d['fire_notification'] != false, // default true
      suhuNotif: d['suhu_notification'] != false, // default true
      timestamp: DateTime.tryParse(d['timestamp']?.toString() ?? ''),
    );
  }

  Future<void> saveConfig(AppConfig config) async {
    await configRef.update({
      'water_tank_height': config.tinggiTandon,
      'water_level_limit': config.batasPeringatanTandon,
      'amoniac_notification': config.amoniaNotif,
      'water_level_notifivation': config.tandonNotif,
      'fire_notification': config.apiNotif,
      'suhu_notification': config.suhuNotif,
    });
  }
}
