import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';
import '../theme/app_text.dart';

/// A scrolling row of pill filters; one is selected.
class AppChips<T> extends StatelessWidget {
  const AppChips({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(999));

    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(r.rw(36)),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        itemCount: items.length,
        separatorBuilder: (_, _) => HGapPx(8),
        itemBuilder: (context, index) {
          final (value, label) = items[index];
          final isSelected = value == selected;
          return Material(
            color: isSelected ? AppColors.navy : AppColors.tile,
            borderRadius: radius,
            child: InkWell(
              onTap: () => onSelected(value),
              borderRadius: radius,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
                child: Center(
                  child: Text(
                    label,
                    style: AppText.label(
                      context,
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
