import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Widget chip kecil untuk menampilkan status (Normal, Waspada, Tinggi, dsb).
class StatusChip extends StatelessWidget {
  final String label;
  final StatusChipType type;
  final double fontSize;

  const StatusChip({
    super.key,
    required this.label,
    this.type = StatusChipType.normal,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color textColor;

    switch (type) {
      case StatusChipType.normal:
        bgColor = AppColors.statusNormal.withValues(alpha: 0.15);
        textColor = AppColors.statusNormal;
        break;
      case StatusChipType.warning:
        bgColor = AppColors.statusWarning.withValues(alpha: 0.15);
        textColor = AppColors.statusWarning;
        break;
      case StatusChipType.info:
        bgColor = AppColors.primary.withValues(alpha: 0.15);
        textColor = AppColors.primary;
        break;
      case StatusChipType.high:
        bgColor = const Color(0xFF2196F3).withValues(alpha: 0.15);
        textColor = const Color(0xFF1976D2);
        break;
      case StatusChipType.active:
        bgColor = AppColors.statusNormal.withValues(alpha: 0.15);
        textColor = AppColors.statusNormal;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

enum StatusChipType { normal, warning, info, high, active }
