import 'package:flutter/material.dart';
import '../models/monitoring_data.dart';
import '../services/firebase_service.dart';
import '../widgets/app_colors.dart';

/// Pengaturan Sistem — baca/tulis ke Firebase /config.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final FirebaseService _service = FirebaseService();
  late TextEditingController _tinggiController;
  late TextEditingController _batasController;
  AppConfig _config = AppConfig.defaults();
  bool _isLoadingConfig = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tinggiController = TextEditingController();
    _batasController = TextEditingController();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    try {
      final cfg = await _service.getConfig();
      if (mounted) {
        setState(() {
          _config = cfg;
          _tinggiController.text = cfg.tinggiTandon.toStringAsFixed(0);
          _batasController.text = cfg.batasPeringatanTandon.toStringAsFixed(0);
          _isLoadingConfig = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingConfig = false);
    }
  }

  Future<void> _simpanSemua() async {
    setState(() => _isSaving = true);
    final tinggi = double.tryParse(_tinggiController.text) ?? _config.tinggiTandon;
    final batas = double.tryParse(_batasController.text) ?? _config.batasPeringatanTandon;
    final updated = _config.copyWith(tinggiTandon: tinggi, batasPeringatanTandon: batas);
    try {
      await _service.saveConfig(updated);
      if (mounted) {
        setState(() { _config = updated; _isSaving = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Pengaturan berhasil disimpan.'),
            backgroundColor: AppColors.statusNormal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e'),
            backgroundColor: AppColors.statusWarning,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _tinggiController.dispose();
    _batasController.dispose();
    super.dispose();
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
              child: _isLoadingConfig
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primary),
                    )
                  : CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              const SizedBox(height: 8),
                              const Text(
                                'Pengaturan Sistem',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Sesuaikan dengan kebutuhan kandang.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),
                              _buildTinggiCard(),
                              const SizedBox(height: 14),
                              _buildBatasTandonCard(),
                              const SizedBox(height: 14),
                              _buildNotifCard(),
                              const SizedBox(height: 24),
                              _buildSimpanButton(),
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



  Widget _buildTinggiCard() => _Card(
        icon: Icons.water_rounded,
        iconColor: const Color(0xFF1976D2),
        title: 'Tinggi Tandon Air',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tinggi Tandon',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
                Text('cm',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: TextField(
                      controller: _tinggiController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: InputBorder.none,
                        hintText: '0',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                      ),
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () async {
                    final t = double.tryParse(_tinggiController.text);
                    if (t != null) {
                      await _service
                          .saveConfig(_config.copyWith(tinggiTandon: t));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content:
                              const Text('Tinggi tandon disimpan.'),
                          backgroundColor: AppColors.statusNormal,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          margin: const EdgeInsets.all(16),
                        ));
                      }
                    }
                  },
                  child: Container(
                    height: 42,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                        color: AppColors.darkBrown,
                        borderRadius: BorderRadius.circular(10)),
                    alignment: Alignment.center,
                    child: const Text('Simpan',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildBatasTandonCard() => _Card(
        icon: Icons.warning_amber_rounded,
        iconColor: AppColors.statusWarning,
        title: 'Batas Peringatan Tandon Air',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Batas Peringatan',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
                Text('%',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: TextField(
                      controller: _batasController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: InputBorder.none,
                        hintText: '0',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                      ),
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () async {
                    final t = double.tryParse(_batasController.text);
                    if (t != null) {
                      await _service
                          .saveConfig(_config.copyWith(batasPeringatanTandon: t));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content:
                              const Text('Batas peringatan disimpan.'),
                          backgroundColor: AppColors.statusNormal,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          margin: const EdgeInsets.all(16),
                        ));
                      }
                    }
                  },
                  child: Container(
                    height: 42,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                        color: AppColors.darkBrown,
                        borderRadius: BorderRadius.circular(10)),
                    alignment: Alignment.center,
                    child: const Text('Simpan',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildNotifCard() => _Card(
        icon: Icons.notifications_rounded,
        iconColor: AppColors.primary,
        title: 'Peringatan & Notifikasi',
        child: Column(
          children: [
            _notifRow(
              label: 'Peringatan Kebakaran',
              desc: 'Notifikasi saat terdeteksi api.',
              value: _config.apiNotif,
              onChanged: (v) =>
                  setState(() => _config = _config.copyWith(apiNotif: v)),
            ),
            const SizedBox(height: 12),
            Divider(color: AppColors.cardBorder, height: 1),
            const SizedBox(height: 12),
            _notifRow(
              label: 'Peringatan Suhu Ekstrem',
              desc: 'Notifikasi saat suhu terlalu dingin atau panas.',
              value: _config.suhuNotif,
              onChanged: (v) =>
                  setState(() => _config = _config.copyWith(suhuNotif: v)),
            ),
            const SizedBox(height: 12),
            Divider(color: AppColors.cardBorder, height: 1),
            const SizedBox(height: 12),
            _notifRow(
              label: 'Kadar Gas Amonia Tinggi',
              desc: 'Peringatan saat kadar gas amonia tinggi.',
              value: _config.amoniaNotif,
              onChanged: (v) =>
                  setState(() => _config = _config.copyWith(amoniaNotif: v)),
            ),
            const SizedBox(height: 12),
            Divider(color: AppColors.cardBorder, height: 1),
            const SizedBox(height: 12),
            _notifRow(
              label: 'Air Tandon Habis',
              desc: 'Peringatan saat air hampir habis.',
              value: _config.tandonNotif,
              onChanged: (v) =>
                  setState(() => _config = _config.copyWith(tandonNotif: v)),
            ),
          ],
        ),
      );

  Widget _notifRow({
    required String label,
    required String desc,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(desc,
                    style: TextStyle(
                        fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 36,
              height: 20,
              decoration: BoxDecoration(
                color:
                    value ? AppColors.statusNormal : AppColors.cardBorder,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 200),
                    left: value ? 17 : 2,
                    top: 2,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _buildSimpanButton() => GestureDetector(
        onTap: _isSaving ? null : _simpanSemua,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            color: _isSaving
                ? AppColors.darkBrown.withValues(alpha: 0.7)
                : AppColors.darkBrown,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.darkBrown.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isSaving)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              else
                const Icon(Icons.save_rounded,
                    color: Colors.white, size: 20),
              const SizedBox(width: 10),
              const Text('Simpan Pengaturan',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ],
          ),
        ),
      );
}

/// Card wrapper untuk pengaturan.
class _Card extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget child;

  const _Card({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
