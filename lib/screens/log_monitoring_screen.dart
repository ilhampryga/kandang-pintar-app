import 'package:flutter/material.dart';
import '../models/monitoring_data.dart';
import '../services/firebase_service.dart';
import '../widgets/app_colors.dart';
import '../widgets/line_chart_card.dart';

class LogMonitoringScreen extends StatefulWidget {
  const LogMonitoringScreen({super.key});
  @override
  State<LogMonitoringScreen> createState() => _LogMonitoringScreenState();
}

class _LogMonitoringScreenState extends State<LogMonitoringScreen> {
  final FirebaseService _service = FirebaseService();
  DateTime? _startDate;
  DateTime? _endDate;
  SensorHistory _history = SensorHistory.empty();
  bool _isLoading = true;

  // null = tampilkan semua; 0-5 = tampilkan hanya grafik yang dipilih
  int? _selectedFilter;

  static const _labels = ['Suhu', 'Kelembapan', 'Amonia', 'Tandon', 'Api', 'Kipas', 'Surya', 'Lampu'];
  static const _icons = [
    Icons.thermostat_rounded, Icons.water_drop_rounded, Icons.science_rounded,
    Icons.water_rounded, Icons.local_fire_department_rounded, Icons.air_rounded,
    Icons.solar_power_rounded, Icons.lightbulb_rounded,
  ];
  static const _colors = [
    Color.fromARGB(255, 119, 214, 31), Color(0xFF1565C0), Color(0xFFE65100),
    Color(0xFF1976D2), Color(0xFFBF360C), Color(0xFF00897B),
    Color(0xFFFF9800), Color(0xFFFFB300),
  ];

  @override
  void initState() {
    super.initState();
    _fetchChartData();
  }

  DateTimeRange? get _selectedRange {
    if (_startDate != null && _endDate != null) {
      return DateTimeRange(start: _startDate!, end: _endDate!);
    }
    return null;
  }

  Future<void> _fetchChartData() async {
    setState(() => _isLoading = true);
    try {
      final data = await _service.getChartData(range: _selectedRange);
      if (mounted) setState(() { _history = data; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _fmtDate(DateTime d) {
    const m = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Ags','Sep','Okt','Nov','Des'];
    return '${d.day.toString().padLeft(2, '0')} ${m[d.month - 1]} ${d.year}';
  }

  bool _show(int idx) => _selectedFilter == null || _selectedFilter == idx;

  // Tema kalender: cream background, aksen hijau tua (sesuai gambar referensi)
  ThemeData _calendarTheme(BuildContext ctx) => Theme.of(ctx).copyWith(
        colorScheme: ColorScheme.light(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          surface: const Color(0xFFF5F3EF),
          onSurface: AppColors.textPrimary,
          surfaceContainerHighest: const Color(0xFFF5F3EF),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFFF5F3EF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      );

  Future<void> _pickStartDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? today,
      firstDate: DateTime(2024, 1, 1),
      lastDate: today,                    // tidak bisa pilih masa depan
      locale: const Locale('id', 'ID'),
      helpText: 'Tanggal Mulai',
      confirmText: 'OK',
      cancelText: 'Batal',
      builder: (ctx, child) => Theme(data: _calendarTheme(ctx), child: child!),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        // Reset end date jika sebelum start date baru
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = null;
        }
      });
      if (_endDate != null) _fetchChartData();
    }
  }

  Future<void> _pickEndDate() async {
    final today = DateTime.now();
    final minDate = _startDate ?? DateTime(2024, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate != null
          ? (_endDate!.isBefore(minDate) ? minDate : _endDate!)
          : today,
      firstDate: minDate,               // harus >= tanggal mulai
      lastDate: today,                  // tidak bisa pilih masa depan
      locale: const Locale('id', 'ID'),
      helpText: 'Tanggal Selesai',
      confirmText: 'OK',
      cancelText: 'Batal',
      builder: (ctx, child) => Theme(data: _calendarTheme(ctx), child: child!),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
      if (_startDate != null) _fetchChartData();
    }
  }

  void _clearRange() {
    setState(() { _startDate = null; _endDate = null; });
    _fetchChartData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const SizedBox(height: 8),
                        const Text('Log Monitoring',
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 14),
                        _dateRangePicker(),
                        const SizedBox(height: 14),
                        _filterChips(),
                        const SizedBox(height: 20),
                        if (_isLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(40),
                              child: CircularProgressIndicator(
                                  color: AppColors.primary),
                            ),
                          )
                        else ...[
                          if (_show(0)) ...[
                            LineChartCard(
                              title: 'Grafik Suhu Kandang (°C)',
                              icon: Icons.thermostat_rounded,
                              lineColor: const Color.fromARGB(255, 119, 214, 31),
                              data: _history.suhuHistory,
                              labels: _history.labels,
                              yUnit: '°C',
                              minThreshold: 21,
                              maxThreshold: 30,
                              staticMinY: 15,
                              staticMaxY: 40,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_show(1)) ...[
                            LineChartCard(
                              title: 'Grafik Kelembapan Udara (%)',
                              icon: Icons.water_drop_rounded,
                              lineColor: const Color(0xFF1565C0),
                              data: _history.kelembapanHistory,
                              labels: _history.labels,
                              yUnit: '%',
                              minThreshold: 30,
                              maxThreshold: 70,
                              staticMinY: 0,
                              staticMaxY: 100,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_show(2)) ...[
                            LineChartCard(
                              title: 'Grafik Kadar Amonia (ppm)',
                              icon: Icons.science_rounded,
                              lineColor: const Color(0xFFE65100),
                              data: _history.amoniaHistory,
                              labels: _history.labels,
                              yUnit: 'ppm',
                              maxThreshold: 20,
                              staticMinY: 0,
                              staticMaxY: 30,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_show(3)) ...[
                            LineChartCard(
                              title: 'Grafik Kapasitas Tandon (%)',
                              icon: Icons.water_rounded,
                              lineColor: const Color(0xFF1976D2),
                              data: _history.tandonHistory.isEmpty
                                  ? [0, 0] : _history.tandonHistory,
                              labels: _history.labels,
                              yUnit: '%',
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_show(4)) ...[
                            _apiStatusCard(),
                            const SizedBox(height: 16),
                          ],
                          if (_show(5)) ...[
                            LineChartCard(
                              title: 'Grafik Kecepatan Kipas (%)',
                              icon: Icons.air_rounded,
                              lineColor: const Color(0xFF00897B),
                              data: _history.fanSpeedHistory.isEmpty
                                  ? [0, 0] : _history.fanSpeedHistory,
                              labels: _history.labels,
                              yUnit: '%',
                              staticMinY: 0,
                              staticMaxY: 100,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_show(6)) ...[
                            LineChartCard(
                              title: 'Grafik Arus Surya (mA)',
                              icon: Icons.solar_power_rounded,
                              lineColor: const Color(0xFFFF9800),
                              data: _history.solarCurrentHistory.isEmpty
                                  ? [0, 0] : _history.solarCurrentHistory,
                              labels: _history.labels,
                              yUnit: 'mA',
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_show(7)) ...[
                            _lampStatusCard(),
                            const SizedBox(height: 16),
                          ],
                        ],
                        const SizedBox(height: 24),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }



  // ── Date range picker — 2 field terpisah ──────────────────────────────────
  Widget _dateRangePicker() {
    final anySelected = _startDate != null || _endDate != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Field: Tanggal Mulai ──
            Expanded(
              child: _DateField(
                label: 'Tanggal Mulai',
                value: _startDate != null ? _fmtDate(_startDate!) : null,
                icon: Icons.calendar_today_rounded,
                onTap: _pickStartDate,
                enabled: true,
              ),
            ),

            // ── Arrow connector ──
            Padding(
              padding: const EdgeInsets.only(top: 28, left: 8, right: 8),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: anySelected ? AppColors.primary : AppColors.textMuted,
              ),
            ),

            // ── Field: Tanggal Selesai ──
            Expanded(
              child: _DateField(
                label: 'Tanggal Selesai',
                value: _endDate != null ? _fmtDate(_endDate!) : null,
                icon: Icons.event_rounded,
                onTap: _pickEndDate,
                // Disable sampai tanggal mulai dipilih
                enabled: _startDate != null,
              ),
            ),
          ],
        ),

        // ── Panduan: jika mulai sudah dipilih tapi selesai belum ──
        if (_startDate != null && _endDate == null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 12, color: AppColors.primary.withValues(alpha: 0.75)),
              const SizedBox(width: 5),
              Text(
                'Sekarang pilih tanggal selesai',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ],

        // ── Tombol reset ──
        if (anySelected) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _clearRange,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.refresh_rounded,
                    size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  'Reset rentang',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── Filter chips ──────────────────────────────────────────────────────────
  Widget _filterChips() => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: List.generate(_labels.length, (i) {
          final active = _selectedFilter == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = active ? null : i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: active ? _colors[i].withValues(alpha: 0.15) : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: active ? _colors[i] : AppColors.cardBorder,
                    width: active ? 1.5 : 1),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(_icons[i],
                    size: 13,
                    color: active ? _colors[i] : AppColors.textSecondary),
                const SizedBox(width: 5),
                Text(_labels[i],
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? _colors[i] : AppColors.textSecondary)),
              ]),
            ),
          );
        }),
      );

  // ── Fire / api status card ────────────────────────────────────────────────
  Widget _apiStatusCard() {
    final api = _history.apiStatusHistory;
    final lbl = _history.labels;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.local_fire_department_rounded,
              size: 18, color: Color(0xFFBF360C)),
          SizedBox(width: 8),
          Text('Status Keamanan Api',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ]),
        const SizedBox(height: 14),
        if (api.isEmpty)
          const Text('Tidak ada data',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12))
        else
          Column(children: List.generate(api.length, (i) {
            final isAman = api[i] == 'Aman';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Text(
                  i < lbl.length ? lbl[i] : '-',
                  style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 28,
                    decoration: BoxDecoration(
                      color: isAman
                          ? AppColors.statusNormal.withValues(alpha: 0.12)
                          : AppColors.statusWarning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: isAman
                              ? AppColors.statusNormal.withValues(alpha: 0.3)
                              : AppColors.statusWarning.withValues(alpha: 0.3)),
                    ),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(children: [
                      Icon(
                        isAman
                            ? Icons.check_circle_rounded
                            : Icons.warning_rounded,
                        size: 14,
                        color: isAman
                            ? AppColors.statusNormal
                            : AppColors.statusWarning,
                      ),
                      const SizedBox(width: 6),
                      Text(api[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isAman
                                ? AppColors.statusNormal
                                : AppColors.statusWarning,
                          )),
                    ]),
                  ),
                ),
              ]),
            );
          })),
      ]),
    );
  }

  Widget _lampStatusCard() {
    final lamp = _history.lampStatusHistory;
    final lbl = _history.labels;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.lightbulb_rounded,
              size: 18, color: Color(0xFFFFB300)),
          SizedBox(width: 8),
          Text('Status Lampu',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ]),
        const SizedBox(height: 14),
        if (lamp.isEmpty)
          const Text('Tidak ada data',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12))
        else
          Column(children: List.generate(lamp.length, (i) {
            final isOn = lamp[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Text(
                  i < lbl.length ? lbl[i] : '-',
                  style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 28,
                    decoration: BoxDecoration(
                      color: isOn
                          ? AppColors.statusNormal.withValues(alpha: 0.12)
                          : AppColors.textMuted.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: isOn
                              ? AppColors.statusNormal.withValues(alpha: 0.3)
                              : AppColors.cardBorder),
                    ),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(children: [
                      Icon(
                        isOn ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
                        size: 14,
                        color: isOn
                            ? AppColors.statusNormal
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(isOn ? 'ON' : 'OFF',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isOn
                                ? AppColors.statusNormal
                                : AppColors.textMuted,
                          )),
                    ]),
                  ),
                ),
              ]),
            );
          })),
      ]),
    );
  }
}

// ─── Reusable date field widget ───────────────────────────────────────────────

class _DateField extends StatelessWidget {
  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  const _DateField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final filled = value != null;
    final effectiveColor = !enabled
        ? AppColors.textMuted
        : filled
            ? AppColors.primary
            : AppColors.textSecondary;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: !enabled
              ? AppColors.background.withValues(alpha: 0.5)
              : filled
                  ? AppColors.primary.withValues(alpha: 0.06)
                  : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: !enabled
                ? AppColors.cardBorder.withValues(alpha: 0.5)
                : filled
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : AppColors.cardBorder,
            width: filled ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: filled ? 0.04 : 0.02),
                blurRadius: 5,
                offset: const Offset(0, 2)),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label atas
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: effectiveColor.withValues(alpha: 0.75),
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 5),
            // Icon + value / placeholder
            Row(
              children: [
                Icon(icon, size: 14, color: effectiveColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value ?? (enabled ? 'Pilih tanggal' : 'Pilih mulai dulu'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          filled ? FontWeight.w700 : FontWeight.w400,
                      color: filled
                          ? AppColors.textPrimary
                          : effectiveColor.withValues(alpha: 0.6),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
