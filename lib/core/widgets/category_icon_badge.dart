import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/icon_mapper.dart';

/// Soft circular or rounded-square icon badge for expense categories.
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.iconKey,
    this.size = 42,
    this.iconSize = 20,
    this.backgroundColor = AppColors.primarySoft,
    this.iconColor = AppColors.primary,
  });

  final String iconKey;
  final double size;
  final double iconSize;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        IconMapper.fromKey(iconKey),
        size: iconSize,
        color: iconColor,
      ),
    );
  }
}
