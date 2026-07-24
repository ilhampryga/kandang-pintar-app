import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'status_chip.dart';

/// Card metrik sensor 2-kolom untuk dashboard.
/// Menampilkan nilai, satuan, status chip, dan keterangan perubahan.
class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconColor;
  final String statusLabel;
  final StatusChipType statusType;
  final String? changeLabel;
  final bool? isUp;
  final Widget? extraWidget;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconColor,
    required this.statusLabel,
    required this.statusType,
    this.changeLabel,
    this.isUp,
    this.extraWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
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
          // Title row — Flexible agar tidak overflow jika teks panjang
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, size: 18, color: iconColor),
            ],
          ),
          const SizedBox(height: 8),

          // Value
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.0,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Extra widget (e.g. progress bar untuk tandon)
          if (extraWidget != null) ...[extraWidget!, const SizedBox(height: 8)],

          // Status + change — pakai Wrap agar otomatis turun baris jika sempit
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(label: statusLabel, type: statusType),
              if (changeLabel != null) ...[
                Icon(
                  (isUp ?? false) ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 11,
                  color: (isUp ?? false)
                      ? AppColors.statusWarning
                      : AppColors.statusNormal,
                ),
                Text(
                  changeLabel!,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
