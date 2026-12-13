import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/phone_launcher.dart';

typedef _Helpline = ({String number, String label, IconData icon});

/// The ones shown up front. 112 is the single number for any emergency.
const _important = <_Helpline>[
  (number: '112', label: 'Emergency', icon: LucideIcons.phoneCall),
  (number: '100', label: 'Police', icon: LucideIcons.siren),
  (number: '108', label: 'Ambulance', icon: LucideIcons.ambulance),
  (number: '101', label: 'Fire', icon: LucideIcons.flame),
];

/// The rest of the all-India short codes, behind "All numbers".
const _others = <_Helpline>[
  (number: '102', label: 'Govt. ambulance', icon: LucideIcons.ambulance),
  (number: '1091', label: 'Women helpline', icon: LucideIcons.shield),
  (number: '181', label: 'Women in distress', icon: LucideIcons.lifeBuoy),
  (number: '1098', label: 'Child helpline', icon: LucideIcons.baby),
  (number: '14567', label: 'Senior citizens', icon: LucideIcons.users),
  (number: '1930', label: 'Cyber fraud', icon: LucideIcons.shieldAlert),
  (number: '1033', label: 'Highway help', icon: LucideIcons.car),
  (number: '139', label: 'Railway help', icon: LucideIcons.trainFront),
  (number: '1078', label: 'Disaster relief', icon: LucideIcons.cloudLightning),
  (number: '1906', label: 'LPG gas leak', icon: LucideIcons.triangleAlert),
  (number: '1912', label: 'Power cut', icon: LucideIcons.zap),
  (number: '14416', label: 'Mental health', icon: LucideIcons.heartHandshake),
];

/// The four most used numbers in a strip; the rest open in a sheet.
class EmergencyHelplines extends StatelessWidget {
  const EmergencyHelplines({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Emergency numbers',
                  style: AppText.headline(context),
                ),
              ),
              TextButton(
                onPressed: () => _showAllHelplines(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brandOrange,
                  padding: EdgeInsets.only(left: r.rw(8)),
                  textStyle: AppText.caption(context),
                ),
                child: const Text('All numbers'),
              ),
            ],
          ),
          VGapPx(6),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, helpline) in _important.indexed) ...[
                  if (index > 0) HGapPx(8),
                  Expanded(child: _QuickDial(helpline: helpline)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _call(BuildContext context, String number) async {
  final messenger = ScaffoldMessenger.of(context);
  await launchPhoneCall(
    number,
    onError: (message) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$message. Dial $number.'))),
  );
}

void _showAllHelplines(BuildContext context) {
  final r = context.r;
  showModalBottomSheet<void>(
    context: context,
    // Above the tab bar and View cart.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    // Its own messenger, so a failed call is reported above the sheet.
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.9,
      child: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Builder(
            builder: (context) => ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + r.rw(16),
              ),
              children: [
                Padding(
                  padding: r.screenPadding.copyWith(top: 0, bottom: r.rw(8)),
                  child: Text(
                    'All emergency numbers',
                    style: AppText.headline(context),
                  ),
                ),
                const _HelplineGrid(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Every number as a box: 112 across the top, the rest two to a row.
class _HelplineGrid extends StatelessWidget {
  const _HelplineGrid();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final gap = r.rw(10);
    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: LayoutBuilder(
        builder: (context, box) {
          final half = (box.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (index, helpline) in [
                ..._important,
                ..._others,
              ].indexed)
                SizedBox(
                  width: index == 0 ? box.maxWidth : half,
                  child: _HelplineBox(helpline: helpline, primary: index == 0),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _HelplineBox extends StatelessWidget {
  const _HelplineBox({required this.helpline, required this.primary});

  final _Helpline helpline;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusLg);
    final foreground = primary ? Colors.white : AppColors.navy;

    return Semantics(
      button: true,
      label: 'Call ${helpline.label}, ${helpline.number}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: () => _call(context, helpline.number),
          child: Ink(
            padding: EdgeInsets.all(r.rw(12)),
            decoration: BoxDecoration(
              color: primary ? AppColors.navy : null,
              borderRadius: radius,
              border: Border.all(
                color: primary ? AppColors.navy : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(helpline.icon, size: r.rw(22), color: foreground),
                HGapPx(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        helpline.number,
                        style: AppText.title(
                          context,
                        ).copyWith(color: foreground),
                      ),
                      Text(
                        helpline.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption(
                          context,
                          color: primary ? Colors.white : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HelplineIcon extends StatelessWidget {
  const _HelplineIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: r.rw(40),
      height: r.rw(40),
      decoration: const BoxDecoration(
        color: AppColors.errorBg,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: r.rw(20), color: AppColors.error),
    );
  }
}

class _QuickDial extends StatelessWidget {
  const _QuickDial({required this.helpline});

  final _Helpline helpline;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusLg);
    return Semantics(
      button: true,
      label: 'Call ${helpline.label}, ${helpline.number}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: () => _call(context, helpline.number),
          child: Ink(
            padding: EdgeInsets.symmetric(
              vertical: r.rw(12),
              horizontal: r.rw(4),
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _HelplineIcon(icon: helpline.icon),
                VGapPx(8),
                Text(helpline.number, style: AppText.title(context)),
                Text(
                  helpline.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
