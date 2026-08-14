import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    this.onBack,
  });

  final int currentStep;
  final int totalSteps;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final progress = currentStep / totalSteps;

    return Padding(
      padding: EdgeInsets.fromLTRB(r.w(0.02), r.h(0.009), r.w(0.041), 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: r.iconMd),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(r.rw(4)),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: r.rh(4),
                backgroundColor: AppColors.border,
                color: AppColors.primary,
              ),
            ),
          ),
          HGapPx(12),
          Text(
            '$currentStep/$totalSteps',
            style: r.bodyMedium.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class OnboardingIconBox extends StatelessWidget {
  const OnboardingIconBox({
    super.key,
    required this.icon,
    this.backgroundColor = const Color(0xFFEEF0FF),
    this.iconColor = AppColors.primary,
    this.sizeFraction = 0.164,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final double sizeFraction;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.sq(sizeFraction);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      child: Icon(icon, color: iconColor, size: size * 0.45),
    );
  }
}

class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: r.w(0.041),
        vertical: r.h(0.017),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: r.sp(22)),
          HGapPx(12),
          Expanded(
            child: Text(
              label,
              style: r.bodyLarge.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HeroIconBox extends StatelessWidget {
  const HeroIconBox({
    super.key,
    required this.icon,
    this.sizeFraction = 0.308,
    this.iconSizeFraction = 0.144,
  });

  final IconData icon;
  final double sizeFraction;
  final double iconSizeFraction;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.sq(sizeFraction);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(r.rw(28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: r.rw(24),
            offset: Offset(0, r.rh(8)),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: r.sq(iconSizeFraction),
      ),
    );
  }
}
