import 'package:flutter/material.dart';
import 'package:hhmmobile/app/theme/app_colors.dart';
import 'package:hhmmobile/app/theme/app_dimens.dart';

class SearchWidget extends StatelessWidget {
  const SearchWidget({
    super.key,
    required this.onTap,
    this.hintText = 'Tìm kiếm coin, xu thế...',
    this.icon = Icons.search_rounded,
  });

  final VoidCallback? onTap;
  final String hintText;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hintColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final iconColor = isDark ? AppColors.neonAqua : AppColors.primary;
    final borderColor =
        isDark ? AppColors.neonAqua.withValues(alpha: 0.35) : AppColors.divider;
    final borderRadius = BorderRadius.circular(AppRadius.pill);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: AppColors.neonAqua.withValues(alpha: 0.10),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: iconColor,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      hintText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: hintColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
