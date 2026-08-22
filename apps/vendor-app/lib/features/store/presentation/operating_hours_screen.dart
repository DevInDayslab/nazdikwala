import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/operating_hours_provider.dart';
import '../domain/operating_hours.dart';

class OperatingHoursScreen extends ConsumerStatefulWidget {
  const OperatingHoursScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  ConsumerState<OperatingHoursScreen> createState() =>
      _OperatingHoursScreenState();
}

class _OperatingHoursScreenState extends ConsumerState<OperatingHoursScreen> {
  bool _isEditing = false;

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _editDay(DaySchedule day) async {
    final updated = await showModalBottomSheet<DaySchedule>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.r.radiusXl),
        ),
      ),
      builder: (_) => _EditDaySheet(initial: day),
    );
    if (!mounted || updated == null) return;
    await ref.read(operatingHoursProvider.notifier).updateDay(updated);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final config = ref.watch(operatingHoursProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(8),
                  r.rh(4),
                  r.rw(12),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('operating_hours_back'),
                      onPressed: _handleBack,
                      icon: Icon(
                        LucideIcons.arrowLeft,
                        size: r.sp(22),
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Operating Hours',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('operating_hours_edit_toggle'),
                      onPressed: () {
                        setState(() => _isEditing = !_isEditing);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.brandOrange,
                        padding: EdgeInsets.symmetric(horizontal: r.rw(8)),
                        minimumSize: Size(r.rw(52), r.rh(40)),
                      ),
                      child: Text(
                        _isEditing ? 'Done' : 'Edit',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenInsets(top: r.rh(8), bottom: r.rh(28)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _AutoAvailabilityCard(
                        enabled: config.autoAvailabilityEnabled,
                        onChanged: (value) {
                          ref
                              .read(operatingHoursProvider.notifier)
                              .setAutoAvailabilityEnabled(value);
                        },
                      ),
                      VGapPx(18),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(r.rw(16)),
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.9),
                          ),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < config.days.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: AppColors.border.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              _DayRow(
                                schedule: config.days[i],
                                isEditing: _isEditing,
                                onEdit: () => _editDay(config.days[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_isEditing) ...[
                        VGapPx(14),
                        Text(
                          'Tap a day to change open hours or mark it closed.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      VGapPx(18),
                      _LunchBreakCard(
                        lunchBreak: config.lunchBreak,
                        onEnabledChanged: (value) {
                          ref
                              .read(operatingHoursProvider.notifier)
                              .setLunchBreakEnabled(value);
                        },
                        onFromChanged: (minutes) {
                          ref
                              .read(operatingHoursProvider.notifier)
                              .setLunchBreakTimes(
                                fromMinutes: minutes,
                                untilMinutes: config.lunchBreak.untilMinutes,
                              );
                        },
                        onUntilChanged: (minutes) {
                          ref
                              .read(operatingHoursProvider.notifier)
                              .setLunchBreakTimes(
                                fromMinutes: config.lunchBreak.fromMinutes,
                                untilMinutes: minutes,
                              );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoAvailabilityCard extends StatelessWidget {
  const _AutoAvailabilityCard({required this.enabled, required this.onChanged});

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(14), r.rw(12), r.rh(14)),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F1F5),
        borderRadius: BorderRadius.circular(r.rw(14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              'When enabled, your store automatically toggles Online / '
              'Offline based on these hours. Turning Online/Offline on the '
              'Dashboard switches you back to manual control.',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          HGapPx(10),
          Switch.adaptive(
            key: const Key('operating_hours_auto_toggle'),
            value: enabled,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.brandOrange,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.border,
          ),
        ],
      ),
    );
  }
}

class _LunchBreakCard extends StatelessWidget {
  const _LunchBreakCard({
    required this.lunchBreak,
    required this.onEnabledChanged,
    required this.onFromChanged,
    required this.onUntilChanged,
  });

  final LunchBreak lunchBreak;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<int> onFromChanged;
  final ValueChanged<int> onUntilChanged;

  Future<void> _pickTime(
    BuildContext context, {
    required String title,
    required int initialMinutes,
    required ValueChanged<int> onPicked,
  }) async {
    final picked = await showSelectTimeDialog(
      context: context,
      title: title,
      initialMinutes: initialMinutes,
    );
    if (picked == null) return;
    onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(14), r.rw(12), r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lunch break',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      'Store goes Offline during this window',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                key: const Key('operating_hours_lunch_toggle'),
                value: lunchBreak.enabled,
                onChanged: onEnabledChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.brandOrange,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: AppColors.border,
              ),
            ],
          ),
          if (lunchBreak.enabled) ...[
            VGapPx(16),
            Row(
              children: [
                Expanded(
                  child: _LunchBreakTimeField(
                    key: const Key('operating_hours_lunch_from'),
                    label: 'BREAK FROM',
                    value: formatMinutesOfDay(lunchBreak.fromMinutes),
                    onTap: () => _pickTime(
                      context,
                      title: 'Break from',
                      initialMinutes: lunchBreak.fromMinutes,
                      onPicked: onFromChanged,
                    ),
                  ),
                ),
                HGapPx(16),
                Expanded(
                  child: _LunchBreakTimeField(
                    key: const Key('operating_hours_lunch_until'),
                    label: 'BREAK UNTIL',
                    value: formatMinutesOfDay(lunchBreak.untilMinutes),
                    onTap: () => _pickTime(
                      context,
                      title: 'Break until',
                      initialMinutes: lunchBreak.untilMinutes,
                      onPicked: onUntilChanged,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Material-style “Enter time” dialog: hour / minute boxes + AM/PM.
Future<int?> showSelectTimeDialog({
  required BuildContext context,
  required int initialMinutes,
  String title = 'Select time',
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _SelectTimeDialog(
      title: title,
      initialMinutes: initialMinutes,
    ),
  );
}

class _SelectTimeDialog extends StatefulWidget {
  const _SelectTimeDialog({
    required this.title,
    required this.initialMinutes,
  });

  final String title;
  final int initialMinutes;

  @override
  State<_SelectTimeDialog> createState() => _SelectTimeDialogState();
}

class _SelectTimeDialogState extends State<_SelectTimeDialog> {
  late final TextEditingController _hourController;
  late final TextEditingController _minuteController;
  late bool _isAm;
  late bool _editingHour;

  final _hourFocus = FocusNode();
  final _minuteFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final clamped = widget.initialMinutes.clamp(0, 24 * 60 - 1);
    final hour24 = clamped ~/ 60;
    final minute = clamped % 60;
    _isAm = hour24 < 12;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    _hourController = TextEditingController(
      text: hour12.toString().padLeft(2, '0'),
    );
    _minuteController = TextEditingController(
      text: minute.toString().padLeft(2, '0'),
    );
    _editingHour = true;
    _hourFocus.addListener(_onFocusChanged);
    _minuteFocus.addListener(_onFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _hourFocus.requestFocus();
      _hourController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _hourController.text.length,
      );
    });
  }

  void _onFocusChanged() {
    setState(() {
      if (_minuteFocus.hasFocus) {
        _editingHour = false;
      } else if (_hourFocus.hasFocus) {
        _editingHour = true;
      }
    });
  }

  @override
  void dispose() {
    _hourFocus.removeListener(_onFocusChanged);
    _minuteFocus.removeListener(_onFocusChanged);
    _hourFocus.dispose();
    _minuteFocus.dispose();
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  int? _parseHour12() {
    final raw = int.tryParse(_hourController.text.trim());
    if (raw == null || raw < 1 || raw > 12) return null;
    return raw;
  }

  int? _parseMinute() {
    final raw = int.tryParse(_minuteController.text.trim());
    if (raw == null || raw < 0 || raw > 59) return null;
    return raw;
  }

  void _submit() {
    final hour12 = _parseHour12();
    final minute = _parseMinute();
    if (hour12 == null || minute == null) return;

    var hour24 = hour12 % 12;
    if (!_isAm) hour24 += 12;
    Navigator.of(context).pop(hour24 * 60 + minute);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.rw(28)),
      ),
      insetPadding: EdgeInsets.symmetric(horizontal: r.rw(28)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(r.rw(24), r.rh(20), r.rw(24), r.rh(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.textSecondary,
              ),
            ),
            VGapPx(20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _TimeDigitBox(
                          key: const Key('select_time_hour'),
                          controller: _hourController,
                          focusNode: _hourFocus,
                          selected: _editingHour,
                          maxLength: 2,
                          onSubmitted: (_) {
                            _minuteFocus.requestFocus();
                            _minuteController.selection = TextSelection(
                              baseOffset: 0,
                              extentOffset: _minuteController.text.length,
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: r.rw(6)),
                        child: Text(
                          ':',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(42),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.1,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _TimeDigitBox(
                          key: const Key('select_time_minute'),
                          controller: _minuteController,
                          focusNode: _minuteFocus,
                          selected: !_editingHour,
                          maxLength: 2,
                          onSubmitted: (_) => _submit(),
                        ),
                      ),
                    ],
                  ),
                ),
                HGapPx(12),
                _AmPmToggle(
                  isAm: _isAm,
                  onChanged: (value) => setState(() => _isAm = value),
                ),
              ],
            ),
            VGapPx(20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  key: const Key('select_time_cancel'),
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandOrange,
                    padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                  ),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('select_time_ok'),
                  onPressed: _submit,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandOrange,
                    padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                  ),
                  child: Text(
                    'OK',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                    ),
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

class _TimeDigitBox extends StatelessWidget {
  const _TimeDigitBox({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.selected,
    required this.maxLength,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool selected;
  final int maxLength;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: r.rh(72),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.brandOrange.withValues(alpha: 0.12)
            : const Color(0xFFF0F1F5),
        borderRadius: BorderRadius.circular(r.rw(12)),
        border: Border.all(
          color: selected ? AppColors.brandOrange : Colors.transparent,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: maxLength,
        style: GoogleFonts.inter(
          fontSize: r.sp(36),
          fontWeight: FontWeight.w700,
          color: selected ? AppColors.brandOrange : AppColors.textPrimary,
          height: 1,
        ),
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        onTap: () {
          controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: controller.text.length,
          );
        },
        onSubmitted: onSubmitted,
      ),
    );
  }
}

class _AmPmToggle extends StatelessWidget {
  const _AmPmToggle({
    required this.isAm,
    required this.onChanged,
  });

  final bool isAm;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: r.rw(56),
      height: r.rh(72),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.rw(10)),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: _AmPmSegment(
              key: const Key('select_time_am'),
              label: 'AM',
              selected: isAm,
              onTap: () => onChanged(true),
              top: true,
            ),
          ),
          Container(height: 1, color: AppColors.border),
          Expanded(
            child: _AmPmSegment(
              key: const Key('select_time_pm'),
              label: 'PM',
              selected: !isAm,
              onTap: () => onChanged(false),
              top: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmPmSegment extends StatelessWidget {
  const _AmPmSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.top,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool top;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: selected ? AppColors.brandOrange : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LunchBreakTimeField extends StatelessWidget {
  const _LunchBreakTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(10)),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: AppColors.textMuted,
                ),
              ),
              VGapPx(6),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: r.sp(20),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.schedule,
    required this.isEditing,
    required this.onEdit,
  });

  final DaySchedule schedule;
  final bool isEditing;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('operating_hours_day_${schedule.day.name}'),
        onTap: isEditing ? onEdit : null,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  schedule.day.label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (schedule.isClosed)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(10),
                    vertical: r.rh(5),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    borderRadius: BorderRadius.circular(r.rw(8)),
                  ),
                  child: Text(
                    'CLOSED',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: AppColors.error,
                    ),
                  ),
                )
              else
                Text(
                  schedule.rangeLabel,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              if (isEditing) ...[
                HGapPx(8),
                Icon(
                  LucideIcons.pencil,
                  size: r.sp(16),
                  color: AppColors.brandOrange,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EditDaySheet extends StatefulWidget {
  const _EditDaySheet({required this.initial});

  final DaySchedule initial;

  @override
  State<_EditDaySheet> createState() => _EditDaySheetState();
}

class _EditDaySheetState extends State<_EditDaySheet> {
  late bool _isClosed;
  late TimeOfDay _open;
  late TimeOfDay _close;

  @override
  void initState() {
    super.initState();
    _isClosed = widget.initial.isClosed;
    _open = _fromMinutes(widget.initial.openMinutes);
    _close = _fromMinutes(widget.initial.closeMinutes);
  }

  TimeOfDay _fromMinutes(int minutes) {
    final clamped = minutes.clamp(0, 24 * 60 - 1);
    return TimeOfDay(hour: clamped ~/ 60, minute: clamped % 60);
  }

  int _toMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

  Future<void> _pickOpen() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _open,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: AppColors.brandOrange),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _open = picked);
  }

  Future<void> _pickClose() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _close,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: AppColors.brandOrange),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _close = picked);
  }

  void _save() {
    Navigator.of(context).pop(
      widget.initial.copyWith(
        isClosed: _isClosed,
        openMinutes: _toMinutes(_open),
        closeMinutes: _toMinutes(_close),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.rw(20),
        r.rh(12),
        r.rw(20),
        r.rh(16) + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: r.rw(36),
              height: r.rh(4),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
            ),
          ),
          VGapPx(16),
          Text(
            widget.initial.day.label,
            style: GoogleFonts.inter(
              fontSize: r.sp(18),
              fontWeight: FontWeight.w800,
              color: AppColors.vendorDark,
            ),
          ),
          VGapPx(4),
          Text(
            'Set open hours or mark this day closed.',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          VGapPx(18),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(6),
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F1F5),
              borderRadius: BorderRadius.circular(r.rw(12)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Closed all day',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Switch.adaptive(
                  key: const Key('edit_day_closed_toggle'),
                  value: _isClosed,
                  onChanged: (value) => setState(() => _isClosed = value),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.error,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: AppColors.border,
                ),
              ],
            ),
          ),
          if (!_isClosed) ...[
            VGapPx(14),
            _TimePickerTile(
              key: const Key('edit_day_open_time'),
              label: 'Opens',
              value: _open.format(context),
              onTap: _pickOpen,
            ),
            VGapPx(10),
            _TimePickerTile(
              key: const Key('edit_day_close_time'),
              label: 'Closes',
              value: _close.format(context),
              onTap: _pickClose,
            ),
          ],
          VGapPx(20),
          SizedBox(
            height: r.buttonHeight,
            child: FilledButton(
              key: const Key('edit_day_save'),
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.vendorDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.rw(14)),
                ),
              ),
              child: Text(
                'Save',
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          VGapPx(8),
        ],
      ),
    );
  }
}

class _TimePickerTile extends StatelessWidget {
  const _TimePickerTile({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(12)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(14),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(12)),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandOrange,
                ),
              ),
              HGapPx(6),
              Icon(
                LucideIcons.clock,
                size: r.sp(16),
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
