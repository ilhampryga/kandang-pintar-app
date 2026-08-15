import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/monitoring_data.dart';
import '../services/firebase_service.dart';
import '../widgets/app_colors.dart';
import '../widgets/status_chip.dart';
import '../widgets/metric_card.dart';
import '../widgets/info_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<dynamic, dynamic>? _sensorData;
  Map<dynamic, dynamic>? _actuatorData;
  bool _isLoading = true;
  String? _error;

  StreamSubscription<DatabaseEvent>? _sensorSub;
  StreamSubscription<DatabaseEvent>? _actuatorSub;
  StreamSubscription<DatabaseEvent>? _configSub;
  AppConfig _config = AppConfig.defaults();

  // TTS
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;

  // Timer TTS & Notifikasi
  Timer? _alertTimer;
  bool _isMuted = false;

  // Local Notifications
  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initNotifications();
    _initTts();
    _subscribeRealtime();
  }

  Future<void> _initNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotif.initialize(settings: initSettings);

    final androidPlugin = _localNotif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      // Minta izin untuk notifikasi (untuk Android 13+)
      await androidPlugin.requestNotificationsPermission();
      
      // Buat channel secara eksplisit untuk menjamin notifikasi muncul sebagai popup
      const channel = AndroidNotificationChannel(
        'kandang_alert_channel_v2',
        'Peringatan !',
        description: 'Notifikasi peringatan dari sensor kandang',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidPlugin.createNotificationChannel(channel);
    }
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    setState(() => _ttsReady = true);
  }

  void _subscribeRealtime() {
    _sensorSub = FirebaseService.sensorLatestRef.onValue.listen(
      (event) {
        if (mounted && event.snapshot.exists) {
          setState(() {
            _sensorData = event.snapshot.value as Map<dynamic, dynamic>?;
            _isLoading = false;
          });
          _checkAndNotify();
        }
      },
      onError: (e) {
        if (mounted) setState(() => _error = e.toString());
      },
    );

    _actuatorSub = FirebaseService.actuatorRef.onValue.listen(
      (event) {
        if (mounted && event.snapshot.exists) {
          setState(() {
            _actuatorData = event.snapshot.value as Map<dynamic, dynamic>?;
          });
        }
      },
    );

    _configSub = FirebaseService.configRef.onValue.listen(
      (event) {
        if (mounted && event.snapshot.exists) {
          final d = Map<String, dynamic>.from(event.snapshot.value as Map);
          double parseDouble(dynamic v) {
            if (v is double) return v;
            if (v is int) return v.toDouble();
            if (v is String) return double.tryParse(v) ?? 0.0;
            return 0.0;
          }
          setState(() {
            _config = AppConfig(
              tinggiTandon: parseDouble(d['water_tank_height']),
              batasPeringatanTandon: d['water_level_limit'] != null ? parseDouble(d['water_level_limit']) : 30.0,
              amoniaNotif: d['amoniac_notification'] != false, // default true
              tandonNotif: d['water_level_notifivation'] != false, // default true
              apiNotif: d['fire_notification'] != false, // default true
              suhuNotif: d['suhu_notification'] != false, // default true
            );
          });
          _checkAndNotify();
        }
      },
    );
  }

  void _checkAndNotify() {
    if (_sensorData == null || !_ttsReady) return;
    final data = FirebaseService.parseLatest(_sensorData, _actuatorData);

    final amoniaAlert = (data.amonia > 20) && _config.amoniaNotif;
    final tandonAlert = (data.kapasitasTandon < _config.batasPeringatanTandon) && _config.tandonNotif;
    final apiAlert = !data.apiAman && _config.apiNotif;
    final dinginAlert = (data.suhu < 20) && _config.suhuNotif;
    final panasAlert = (data.suhu > 29) && _config.suhuNotif;
    final hasAlert = amoniaAlert || tandonAlert || apiAlert || dinginAlert || panasAlert;

    // Jika keadaan sudah normal, batalkan timer peringatan
    if (!hasAlert) {
      _alertTimer?.cancel();
      _alertTimer = null;
      // Opsional: reset kondisi mute bila sudah normal lagi
      if (_isMuted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _isMuted = false);
        });
      }
      return;
    }

    // Jika ada peringatan tapi belum jalan atau perlu diperbarui
    if (hasAlert && _alertTimer == null && !_isMuted) {
      _triggerTts(amoniaAlert, tandonAlert, apiAlert, dinginAlert, panasAlert);
      _alertTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!_isMuted) {
          final currentData = FirebaseService.parseLatest(_sensorData, _actuatorData);
          final currentAmoniaAlert = (currentData.amonia > 20) && _config.amoniaNotif;
          final currentTandonAlert = (currentData.kapasitasTandon < _config.batasPeringatanTandon) && _config.tandonNotif;
          final currentApiAlert = !currentData.apiAman && _config.apiNotif;
          final currentDinginAlert = (currentData.suhu < 20) && _config.suhuNotif;
          final currentPanasAlert = (currentData.suhu > 29) && _config.suhuNotif;
          
          if (!currentAmoniaAlert && !currentTandonAlert && !currentApiAlert && !currentDinginAlert && !currentPanasAlert) {
            _alertTimer?.cancel();
            _alertTimer = null;
          } else {
            _triggerTts(currentAmoniaAlert, currentTandonAlert, currentApiAlert, currentDinginAlert, currentPanasAlert);
          }
        } else {
          _alertTimer?.cancel();
          _alertTimer = null;
        }
      });
    }
  }

  void _triggerTts(bool amoniaAlert, bool tandonAlert, bool apiAlert, bool dinginAlert, bool panasAlert) {
    List<String> messages = [];
    if (apiAlert) messages.add('Peringatan, terdeteksi api');
    if (dinginAlert) messages.add('Peringatan suhu di bawah 20 derajat');
    else if (panasAlert) messages.add('Peringatan suhu di atas 30 derajat');
    
    if (amoniaAlert) messages.add('Kadar gas amonia tinggi');
    if (tandonAlert) messages.add('Air tandon hampir habis');

    String msg = messages.join(' dan ');
    _tts.speak(msg);
    _showPushNotification('Peringatan !', msg);
  }

  Future<void> _showPushNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'kandang_alert_channel_v2',
      'Peringatan',
      channelDescription: 'Notifikasi peringatan dari sensor kandang',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);
    await _localNotif.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  @override
  void dispose() {
    _sensorSub?.cancel();
    _actuatorSub?.cancel();
    _configSub?.cancel();
    _alertTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  // ─── Status helpers (logika baru) ─────────────────────────────────────────

  // Suhu: 0–23 Dingin, 23–27 Normal, >27 Panas
  String _suhuLabel(double v) {
    if (v < 23) return 'Dingin';
    if (v <= 27) return 'Normal';
    return 'Panas';
  }

  StatusChipType _suhuStatus(double v) {
    if (v >= 23 && v <= 27) return StatusChipType.normal;
    return StatusChipType.warning;
  }

  // Kelembapan: 0–40 Kering, 40–60 Normal, 60–100 Basah
  String _kelembapanLabel(double v) {
    if (v < 40) return 'Kering';
    if (v <= 60) return 'Normal';
    return 'Basah';
  }

  StatusChipType _kelembapanStatus(double v) {
    if (v >= 40 && v <= 60) return StatusChipType.normal;
    return StatusChipType.warning;
  }

  // Amonia: 0–15 Normal, 15–20 Sedang, >20 Tinggi
  String _amoniaLabel(double v) {
    if (v < 15) return 'Normal';
    if (v <= 20) return 'Sedang';
    return 'Tinggi';
  }

  StatusChipType _amoniaStatus(double v) {
    if (v < 15) return StatusChipType.normal;
    if (v <= 20) return StatusChipType.info;
    return StatusChipType.warning;
  }

  // Tandon
  String _tandonLabel(double v) {
    if (v < 30) return 'Hampir Habis';
    if (v < _config.batasPeringatanTandon && _config.batasPeringatanTandon > 30) return 'Peringatan';
    if (v <= 60) return 'Normal';
    return 'Penuh';
  }

  StatusChipType _tandonStatus(double v) {
    if (v < 30) return StatusChipType.warning;
    if (v < _config.batasPeringatanTandon && _config.batasPeringatanTandon > 30) return StatusChipType.warning;
    if (v <= 60) return StatusChipType.normal;
    return StatusChipType.high;
  }

  String _kondisiLabel(MonitoringData d) {
    if (!d.apiAman) return 'Bahaya';
    if (d.amonia > 20 || d.kapasitasTandon < 30) return 'Waspada';
    if (d.amonia > 15 || d.suhu < 23 || d.suhu > 27 || d.kapasitasTandon < _config.batasPeringatanTandon) return 'Waspada';
    return 'Normal';
  }

  String _kondisiPesan(MonitoringData d) {
    if (!d.apiAman) return 'Terdeteksi api! Segera periksa kandang.';
    if (d.amonia > 20) return 'Kadar gas amonia sangat tinggi! Segera ventilasi kandang.';
    if (d.kapasitasTandon < 30) return 'Kapasitas tandon air hampir habis, segera isi ulang.';
    if (d.kapasitasTandon < _config.batasPeringatanTandon) return 'Kapasitas tandon air pada level peringatan.';
    if (d.amonia > 15) return 'Gas amonia mulai meningkat ke level sedang, pantau terus.';
    if (d.suhu < 23) return 'Suhu kandang terlalu dingin, periksa sistem pemanas.';
    if (d.suhu > 27) return 'Suhu kandang terlalu panas, perhatikan ventilasi.';
    if (d.kelembapan < 40) return 'Kelembapan udara terlalu kering.';
    if (d.kelembapan > 60) return 'Kelembapan udara terlalu basah.';
    return 'Kondisi kandang dalam keadaan baik dan stabil.';
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_error != null) return _buildError();
    if (_isLoading) return _buildLoading();
    final data = FirebaseService.parseLatest(_sensorData, _actuatorData);
    return _buildContent(data);
  }

  Widget _buildLoading() => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 16),
              Text('Memuat data...',
                  style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
      );

  Widget _buildError() => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Gagal terhubung ke Firebase.\n$_error',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.statusWarning),
            ),
          ),
        ),
      );

  Widget _buildContent(MonitoringData data) {
    final amoniaAlert = (data.amonia > 20) && _config.amoniaNotif;
    final tandonAlert = (data.kapasitasTandon < _config.batasPeringatanTandon) && _config.tandonNotif;
    final apiAlert = !data.apiAman && _config.apiNotif;
    final dinginAlert = (data.suhu < 20) && _config.suhuNotif;
    final panasAlert = (data.suhu > 29) && _config.suhuNotif;
    final hasAlert = amoniaAlert || tandonAlert || apiAlert || dinginAlert || panasAlert;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 12),
                  _buildGreeting(data),
                  const SizedBox(height: 16),

                  // ── Alert Banner ──
                  if (hasAlert) ...[
                    _buildAlertBanner(amoniaAlert, tandonAlert, apiAlert, dinginAlert, panasAlert, data),
                    const SizedBox(height: 12),
                  ],

                  _buildKondisiCard(data),
                  const SizedBox(height: 16),
                  _buildSensorGrid(data),
                  const SizedBox(height: 16),
                  _buildApiCard(data),
                  const SizedBox(height: 12),
                  _buildLampuCard(data),
                  const SizedBox(height: 12),
                  _buildKipasCard(data),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Alert Banner ──────────────────────────────────────────────────────────
  Widget _buildAlertBanner(bool amoniaAlert, bool tandonAlert, bool apiAlert, bool dinginAlert, bool panasAlert, MonitoringData data) {
    final alerts = <_AlertItem>[];
    if (apiAlert) {
      alerts.add(_AlertItem(
        icon: Icons.local_fire_department_rounded,
        text: 'Peringatan, terdeteksi api',
        color: const Color(0xFFD32F2F),
      ));
    }
    if (dinginAlert) {
      alerts.add(_AlertItem(
        icon: Icons.ac_unit_rounded,
        text: 'Peringatan suhu di bawah 20 derajat',
        color: const Color(0xFF1976D2),
      ));
    } else if (panasAlert) {
      alerts.add(_AlertItem(
        icon: Icons.thermostat_rounded,
        text: 'Peringatan suhu di atas 30 derajat',
        color: const Color(0xFFD32F2F),
      ));
    }
    if (amoniaAlert) {
      alerts.add(_AlertItem(
        icon: Icons.science_rounded,
        text: 'Kadar gas amonia melebihi batas aman (> 20 ppm)',
        color: const Color(0xFFBF360C),
      ));
    }
    if (tandonAlert) {
      alerts.add(_AlertItem(
        icon: Icons.water_rounded,
        text: data.kapasitasTandon < 30 ? 'Tandon air Hampir Habis (< 30%)' : 'Tandon air mencapai batas peringatan (< ${_config.batasPeringatanTandon.toInt()}%)',
        color: const Color(0xFF1565C0),
      ));
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.statusWarning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.statusWarning.withValues(alpha: 0.4)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.warning_amber_rounded,
                size: 16, color: AppColors.statusWarning),
            const SizedBox(width: 6),
            Text(
              'Peringatan',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.statusWarning,
              ),
            ),
            const Spacer(),
            // Tombol mute/unmute TTS
            GestureDetector(
              onTap: () {
                setState(() {
                  _isMuted = !_isMuted;
                  if (_isMuted) {
                    _tts.stop();
                  } else {
                    // Panggil fungsi notify agar timer jalan ulang
                    _checkAndNotify();
                  }
                });
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.statusWarning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                      _isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      size: 13,
                      color: AppColors.statusWarning),
                  const SizedBox(width: 4),
                  Text(_isMuted ? 'Bisu' : 'Suara',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.statusWarning)),
                ]),
              ),
            ),
          ]),
          ...alerts.map((a) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  Icon(a.icon, size: 13, color: a.color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(a.text,
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500)),
                  ),
                ]),
              )),
        ],
      ),
    );
  }

  String _getGreetingText() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi !';
    if (hour < 15) return 'Selamat Siang !';
    if (hour < 18) return 'Selamat Sore !';
    return 'Selamat Malam !';
  }

  Widget _buildGreeting(MonitoringData data) {
    // Menggunakan batas waktu 1 menit (60 detik) untuk realtime
    final bool isConnected = DateTime.now().difference(data.timestamp).abs().inSeconds <= 60;

    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_getGreetingText(),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          Row(children: [
            _pill(
              isConnected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              isConnected ? const Color(0xFF1976D2) : AppColors.statusWarning,
              isConnected ? 'Terhubung' : 'Terputus',
            ),
          ]),
        ],
      );
  }

  Widget _pill(IconData icon, Color color, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 8, color: color),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ]),
      );

  Widget _buildKondisiCard(MonitoringData data) {
    final label = _kondisiLabel(data);
    final Color badgeColor = label == 'Normal'
        ? const Color(0xFFFFD966)
        : label == 'Waspada'
            ? AppColors.primary
            : label == 'Bahaya'
                ? const Color(0xFFE65100)
                : AppColors.statusWarning;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Kondisi Kandang\nSaat Ini',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.35)),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: badgeColor),
              ),
              child: Text(label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor == const Color(0xFFFFD966)
                        ? const Color(0xFF8A6200)
                        : badgeColor,
                  )),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded,
              size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_kondisiPesan(data),
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.5)),
          ),
        ]),

      ]),
    );
  }
  Widget _buildSensorGrid(MonitoringData data) {
    final double batteryPercentage = ((data.batteryVoltage - 10) / (12 - 10)) * 100;
    final int clampedBattery = batteryPercentage.clamp(0.0, 100.0).toInt();

    return Column(children: [
        Row(children: [
          Expanded(
            child: MetricCard(
              title: 'Suhu Kandang',
              value: data.suhu.toStringAsFixed(1),
              unit: '°C',
              icon: Icons.thermostat_rounded,
              iconColor: const Color.fromARGB(255, 119, 214, 31),
              statusLabel: _suhuLabel(data.suhu),
              statusType: _suhuStatus(data.suhu),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MetricCard(
              title: 'Kelembapan Udara',
              value: data.kelembapan.toStringAsFixed(0),
              unit: '%',
              icon: Icons.water_drop_rounded,
              iconColor: const Color(0xFF42A5F5),
              statusLabel: _kelembapanLabel(data.kelembapan),
              statusType: _kelembapanStatus(data.kelembapan),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: MetricCard(
              title: 'Kadar Gas Amonia',
              value: data.amonia.toStringAsFixed(0),
              unit: 'ppm',
              icon: Icons.science_rounded,
              iconColor: AppColors.statusWarning,
              statusLabel: _amoniaLabel(data.amonia),
              statusType: _amoniaStatus(data.amonia),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MetricCard(
              title: 'Kapasitas Tandon',
              value: data.kapasitasTandon.toStringAsFixed(0),
              unit: '%',
              icon: Icons.water_rounded,
              iconColor: const Color(0xFF1976D2),
              statusLabel: _tandonLabel(data.kapasitasTandon),
              statusType: _tandonStatus(data.kapasitasTandon),
              extraWidget: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (data.kapasitasTandon / 100).clamp(0.0, 1.0),
                  backgroundColor: const Color(0xFFBBDEFB),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    data.kapasitasTandon < 30
                        ? AppColors.statusWarning
                        : const Color(0xFF1976D2),
                  ),
                  minHeight: 7,
                ),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: MetricCard(
              title: 'Kapasitas Baterai',
              value: clampedBattery.toString(),
              unit: '%',
              icon: Icons.battery_charging_full_rounded,
              iconColor: const Color(0xFF4CAF50),
              statusLabel: clampedBattery > 20 ? 'Aman' : 'Lemah',
              statusType: clampedBattery > 20 ? StatusChipType.normal : StatusChipType.warning,
              extraWidget: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${data.batteryVoltage.toStringAsFixed(1)}V • ${data.batteryCurrent.toStringAsFixed(1)}mA',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: clampedBattery / 100,
                      backgroundColor: const Color(0xFFC8E6C9),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        clampedBattery > 20
                            ? const Color(0xFF4CAF50)
                            : AppColors.statusWarning,
                      ),
                      minHeight: 7,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MetricCard(
              title: 'Arus Panel Surya',
              value: data.solarCurrent.toStringAsFixed(1),
              unit: 'mA',
              icon: Icons.solar_power_rounded,
              iconColor: const Color(0xFFFF9800),
              statusLabel: data.solarCurrent > 0 ? 'Mengisi' : 'Standby',
              statusType: data.solarCurrent > 0 ? StatusChipType.normal : StatusChipType.info,
              extraWidget: Text(
                '${data.solarVoltage.toStringAsFixed(1)}V • ${data.solarCurrent.toStringAsFixed(1)}mA',
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ]),
      ]);
  }

  Widget _buildApiCard(MonitoringData data) => InfoCard(
        title: 'Peringatan Kebakaran',
        icon: Icons.local_fire_department_rounded,
        iconColor: const Color(0xFFFF7043),
        children: [
          Text(data.fireStatus,
              style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          StatusChip(
            label: data.apiAman ? 'Normal' : 'Bahaya',
            type: data.apiAman
                ? StatusChipType.normal
                : StatusChipType.warning,
          ),
        ],
      );

  Widget _buildLampuCard(MonitoringData data) => InfoCard(
        title: 'Lampu',
        icon: Icons.lightbulb_rounded,
        iconColor: const Color(0xFFFFB300),
        badge: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: (data.lampuMenyala
                    ? AppColors.statusNormal
                    : AppColors.textMuted)
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.circle,
                size: 7,
                color: data.lampuMenyala
                    ? AppColors.statusNormal
                    : AppColors.textMuted),
            const SizedBox(width: 4),
            Text(data.lampuMenyala ? 'Hidup' : 'Mati',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: data.lampuMenyala
                        ? AppColors.statusNormal
                        : AppColors.textMuted)),
          ]),
        ),
        children: const [
          Text('Status pencahayaan kandang',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      );

  Widget _buildKipasCard(MonitoringData data) => InfoCard(
        title: 'Kipas',
        icon: Icons.air_rounded,
        iconColor: const Color(0xFF42A5F5),
        badge: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: (data.kipasMenyala
                    ? AppColors.statusNormal
                    : AppColors.textMuted)
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.circle,
                size: 7,
                color: data.kipasMenyala
                    ? AppColors.statusNormal
                    : AppColors.textMuted),
            const SizedBox(width: 4),
            Text(data.kipasMenyala ? 'Menyala' : 'Mati',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: data.kipasMenyala
                        ? AppColors.statusNormal
                        : AppColors.textMuted)),
          ]),
        ),
        children: [
          Text('Kecepatan Kipas',
              style:
                  TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text('${data.fanSpeedRpm} %',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.statusNormal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.circle, size: 7, color: AppColors.statusNormal),
              const SizedBox(width: 5),
              Text(data.kecepatanKipas,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.statusNormal)),
            ]),
          ),
        ],
      );
}

class _AlertItem {
  final IconData icon;
  final String text;
  final Color color;
  const _AlertItem(
      {required this.icon, required this.text, required this.color});
}
