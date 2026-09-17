import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../store/application/operating_hours_provider.dart';
import '../../store/domain/operating_hours.dart';
import '../application/vendor_onboarding_provider.dart';
import '../../vendor/application/vendor_home.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../vendor/domain/vendor_profile.dart';
import '../application/vendor_onboarding_submit.dart';
import '../domain/onboarding_steps.dart';

/// Final onboarding step — simple open/close hours + weekly off, then launch.
class StoreTimingsScreen extends ConsumerStatefulWidget {
  const StoreTimingsScreen({
    super.key,
    required this.shopName,
    required this.launchCtaLabel,
  });

  final String shopName;
  final String launchCtaLabel;

  @override
  ConsumerState<StoreTimingsScreen> createState() => _StoreTimingsScreenState();
}

class _StoreTimingsScreenState extends ConsumerState<StoreTimingsScreen> {
  late bool _sameHoursEveryDay;
  late int _openMinutes;
  late int _closeMinutes;
  late Set<Weekday> _weeklyOff;
  bool _launching = false;

  @override
  void initState() {
    super.initState();
    final config = ref.read(operatingHoursProvider);
    _hydrateFrom(config);
  }

  void _hydrateFrom(OperatingHoursConfig config) {
    final openDays = config.days.where((day) => !day.isClosed).toList();
    final closedDays = config.days.where((day) => day.isClosed).map((d) => d.day);

    _weeklyOff = closedDays.isEmpty
        ? {Weekday.sunday}
        : closedDays.toSet();
    _weeklyOff = _withAtLeastOneOpenDay(_weeklyOff);

    final sample = openDays.isNotEmpty
        ? openDays.first
        : config.days.firstWhere(
            (day) => day.day != Weekday.sunday,
            orElse: () => config.days.first,
          );

    _openMinutes = sample.openMinutes;
    _closeMinutes = sample.closeMinutes;
    _sameHoursEveryDay = openDays.length <= 1 ||
        openDays.every(
          (day) =>
              day.openMinutes == sample.openMinutes &&
              day.closeMinutes == sample.closeMinutes,
        );
  }

  OperatingHoursConfig _buildConfig() {
    final weeklyOff = _withAtLeastOneOpenDay(_weeklyOff);
    return OperatingHoursConfig(
      autoAvailabilityEnabled: true,
      manualOnline: true,
      days: [
        for (final day in Weekday.values)
          DaySchedule(
            day: day,
            isClosed: weeklyOff.contains(day),
            openMinutes: _openMinutes,
            closeMinutes: _closeMinutes,
          ),
      ],
    );
  }

  /// Weekly off can be empty (open every day) but never all 7 days closed.
  Set<Weekday> _withAtLeastOneOpenDay(Set<Weekday> weeklyOff) {
    if (weeklyOff.length < Weekday.values.length) return weeklyOff;
    return {...weeklyOff}..remove(Weekday.monday);
  }

  void _showKeepOneDayOpenMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Keep at least one day open')),
    );
  }

  Future<void> _persist() {
    return ref.read(operatingHoursProvider.notifier).replaceAll(_buildConfig());
  }

  Future<void> _pickTime({required bool isOpen}) async {
    final minutes = isOpen ? _openMinutes : _closeMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final value = picked.hour * 60 + picked.minute;
      if (isOpen) {
        _openMinutes = value;
      } else {
        _closeMinutes = value;
      }
    });
    await _persist();
  }

  Future<void> _toggleWeeklyOff(Weekday day) async {
    if (_weeklyOff.contains(day)) {
      setState(() => _weeklyOff = {..._weeklyOff}..remove(day));
      await _persist();
      return;
    }
    if (_weeklyOff.length >= Weekday.values.length - 1) {
      _showKeepOneDayOpenMessage();
      return;
    }
    setState(() => _weeklyOff = {..._weeklyOff, day});
    await _persist();
  }

  Future<void> _onLaunch() async {
    if (_launching) return;
    if (_weeklyOff.length >= Weekday.values.length) {
      _showKeepOneDayOpenMessage();
      return;
    }
    setState(() => _launching = true);
    await _persist();
    final config = _buildConfig();
    ref.read(vendorOnboardingDraftProvider.notifier).update(
          (draft) => draft.copyWith(
            shopName: widget.shopName,
            operatingHours: config,
          ),
        );

    try {
      final created = await submitVendorOnboarding(ref);
      ref.invalidate(myVendorProvider);
      if (!mounted) return;
      final vendor = VendorProfile.fromJson({
        ...created,
        'name': created['name'] ?? widget.shopName,
      });
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => vendorHomeFor(vendor),
        ),
        (_) => false,
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException ? error.message : error.toString(),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  String get _weeklyOffCaption {
    if (_weeklyOff.isEmpty) return 'No weekly off selected';
    final labels = Weekday.values
        .where(_weeklyOff.contains)
        .map((day) => day.label)
        .toList();
    if (labels.length == 1) return '${labels.first} marked closed';
    if (labels.length == 2) {
      return '${labels[0]} & ${labels[1]} marked closed';
    }
    final head = labels.sublist(0, labels.length - 1).join(', ');
    return '$head & ${labels.last} marked closed';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VGapPx(16),
              Padding(
                padding: r.screenPadding,
                child: Row(
                  children: [
                    const _BackButton(),
                    HGapPx(12),
                    const Expanded(
                      child: _StepProgress(
                        currentStep: OnboardingSteps.storeTimings,
                        totalSteps: OnboardingSteps.total,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VGapPx(28),
                      Text(
                        'When are you open?',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(26),
                          fontWeight: FontWeight.w800,
                          color: AppColors.vendorDark,
                          height: 1.2,
                          letterSpacing: -0.4,
                        ),
                      ),
                      VGapPx(10),
                      Text(
                        'Your store goes Online and Offline automatically on '
                        'these hours. You can override any time from the '
                        'Dashboard.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      VGapPx(28),
                      _SameHoursToggle(
                        value: _sameHoursEveryDay,
                        onChanged: (value) {
                          setState(() => _sameHoursEveryDay = value);
                        },
                      ),
                      VGapPx(16),
                      Row(
                        children: [
                          Expanded(
                            child: _TimeCard(
                              key: const Key('store_timings_opens_at'),
                              label: 'OPENS AT',
                              minutes: _openMinutes,
                              onTap: () => _pickTime(isOpen: true),
                            ),
                          ),
                          HGapPx(12),
                          Expanded(
                            child: _TimeCard(
                              key: const Key('store_timings_closes_at'),
                              label: 'CLOSES AT',
                              minutes: _closeMinutes,
                              onTap: () => _pickTime(isOpen: false),
                            ),
                          ),
                        ],
                      ),
                      VGapPx(28),
                      Text(
                        'WEEKLY OFF',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      VGapPx(14),
                      _WeeklyOffRow(
                        selected: _weeklyOff,
                        onToggle: _toggleWeeklyOff,
                      ),
                      VGapPx(10),
                      Text(
                        _weeklyOffCaption,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12.5),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      VGapPx(20),
                      const _TipBanner(),
                      VGapPx(24),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: r.screenPadding,
                child: SizedBox(
                  width: double.infinity,
                  height: r.rh(54),
                  child: ElevatedButton(
                    key: const Key('store_timings_launch'),
                    onPressed: _launching ? null : _onLaunch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.radiusMd),
                      ),
                      textStyle: GoogleFonts.inter(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: _launching
                        ? SizedBox(
                            width: r.sp(22),
                            height: r.sp(22),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(widget.launchCtaLabel),
                  ),
                ),
              ),
              VGapPx(24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SameHoursToggle extends StatelessWidget {
  const _SameHoursToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: Text(
            'Same hours every day',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w600,
              color: AppColors.vendorDark,
            ),
          ),
        ),
        Switch.adaptive(
          key: const Key('store_timings_same_hours'),
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.brandOrange,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: AppColors.border,
        ),
      ],
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({
    super.key,
    required this.label,
    required this.minutes,
    required this.onTap,
  });

  final String label;
  final int minutes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(14)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(16),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(14)),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 1.0,
                ),
              ),
              VGapPx(8),
              Text(
                _formatMinutes(minutes),
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w800,
                  color: AppColors.vendorDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyOffRow extends StatelessWidget {
  const _WeeklyOffRow({required this.selected, required this.onToggle});

  final Set<Weekday> selected;
  final ValueChanged<Weekday> onToggle;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < Weekday.values.length; i++)
          _DayCircle(
            key: Key('store_timings_off_${Weekday.values[i].name}'),
            letter: _letters[i],
            selected: selected.contains(Weekday.values[i]),
            onTap: () => onToggle(Weekday.values[i]),
            size: r.rw(40),
          ),
      ],
    );
  }
}

class _DayCircle extends StatelessWidget {
  const _DayCircle({
    super.key,
    required this.letter,
    required this.selected,
    required this.onTap,
    required this.size,
  });

  final String letter;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppColors.vendorDark : const Color(0xFFF3F4F6),
          ),
          child: Text(
            letter,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TipBanner extends StatelessWidget {
  const _TipBanner();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(14), r.rw(14), r.rh(14)),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E8),
        borderRadius: BorderRadius.circular(r.rw(14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '*',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.brandOrange,
              height: 1.2,
            ),
          ),
          HGapPx(8),
          Expanded(
            child: Text(
              'Add a lunch break or different weekend hours later from '
              'Store → Operating Hours.',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                color: AppColors.vendorDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatMinutes(int minutes) {
  final clamped = minutes.clamp(0, 24 * 60 - 1);
  final hour24 = clamped ~/ 60;
  final minute = clamped % 60;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final mm = minute.toString().padLeft(2, '0');
  final hh = hour12.toString().padLeft(2, '0');
  return '$hh:$mm $period';
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: () => Navigator.maybePop(context),
      child: Tooltip(
        message: 'Back',
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(r.radiusSm),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            Icons.chevron_left_rounded,
            size: r.sp(22),
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Text(
          'Step $currentStep of $totalSteps',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        HGapPx(12),
        Expanded(
          child: Row(
            children: List.generate(totalSteps, (index) {
              final isActive = index < currentStep;
              return Expanded(
                child: Container(
                  height: r.rh(4),
                  margin: EdgeInsets.only(left: index == 0 ? 0 : r.rw(4)),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.brandOrange
                        : const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(r.rw(4)),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
