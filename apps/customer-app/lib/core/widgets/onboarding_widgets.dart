import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';

/// Gloxal wordmark shown centred at the top of every onboarding screen.
class OnboardingBrandBar extends StatelessWidget {
  const OnboardingBrandBar({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: EdgeInsets.only(top: r.rh(12), bottom: r.rh(4)),
      child: Center(
        child: Image.asset(
          'assets/branding/gloxal_wordmark.png',
          height: r.rw(44),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

/// Wordmark, then a row with back chevron, progress bars and "Step x of y".
/// Pass [totalSteps] 0 for a screen outside the numbered steps (OTP).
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

    // No progress steps: keep the back chevron on the same row as the logo.
    if (totalSteps == 0) {
      return Stack(
        alignment: Alignment.center,
        children: [
          const OnboardingBrandBar(),
          if (onBack != null)
            Positioned(
              left: r.rw(4),
              top: r.rh(12) + r.rw(22) - 24,
              child: IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: r.rw(20),
                  color: AppColors.navy,
                ),
              ),
            ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const OnboardingBrandBar(),
        Padding(
          padding: EdgeInsets.fromLTRB(
            onBack == null ? r.screenPadding.left : r.rw(4),
            r.rh(4),
            r.screenPadding.right,
            0,
          ),
          child: SizedBox(
            height: r.rw(44),
            child: Row(
              children: [
                if (onBack != null)
                  IconButton(
                    onPressed: onBack,
                    tooltip: 'Back',
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: r.rw(20),
                      color: AppColors.navy,
                    ),
                  ),
                if (totalSteps > 0) ...[
                  HGapPx(4),
                  Expanded(
                    child: Row(
                      children: [
                        for (var i = 1; i <= totalSteps; i++) ...[
                          if (i > 1) HGapPx(6),
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: r.rw(5),
                              decoration: BoxDecoration(
                                color: i <= currentStep
                                    ? AppColors.navy
                                    : AppColors.border,
                                borderRadius: BorderRadius.circular(r.rw(4)),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  HGapPx(14),
                  Text(
                    'Step $currentStep of $totalSteps',
                    style: r.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ] else
                  const Spacer(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Big 3D illustration: a main image with an optional smaller accent
/// overlapping its lower-right, over a soft floor shadow.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    super.key,
    required this.asset,
    this.accent,
    this.accentAlignment = const Alignment(0.9, 0.75),
    this.size = 200,
  });

  /// Design height in logical px (scaled).
  final double size;

  final String asset;
  final String? accent;
  final Alignment accentAlignment;

  static const dir = 'assets/images/onboarding';

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(this.size);
    return SizedBox(
      width: size * 1.25,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            '$dir/$asset.png',
            width: size * 0.86,
            height: size * 0.86,
            filterQuality: FilterQuality.medium,
          ),
          if (accent != null)
            Align(
              alignment: accentAlignment,
              child: Image.asset(
                '$dir/$accent.png',
                width: size * 0.48,
                height: size * 0.48,
                filterQuality: FilterQuality.medium,
              ),
            ),
        ],
      ),
    );
  }
}

/// Centred title + subtitle block used under the illustration.
class OnboardingTitle extends StatelessWidget {
  const OnboardingTitle({super.key, required this.title, this.subtitle});

  final String title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: r.titleLarge.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
              fontSize: r.sp(26),
              height: 1.2,
              letterSpacing: -0.4,
            ),
          ),
          if (subtitle != null) ...[
            VGapPx(10),
            DefaultTextStyle.merge(
              textAlign: TextAlign.center,
              style: r.bodyLarge.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
              child: subtitle!,
            ),
          ],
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
      padding: EdgeInsets.symmetric(horizontal: r.w(0.041), vertical: r.rh(11)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: r.sp(20)),
          HGapPx(14),
          Expanded(
            child: Text(
              label,
              style: r.bodyLarge.copyWith(
                fontSize: r.sp(14),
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
      child: Icon(icon, color: Colors.white, size: r.sq(iconSizeFraction)),
    );
  }
}
