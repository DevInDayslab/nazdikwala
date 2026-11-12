import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/phone_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/customer_avatar.dart';
import '../domain/order_details.dart';
import '../domain/rider_assignment.dart';
import 'rider_assignment_sheet.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({
    super.key,
    this.details = OrderDetails.preview,
    this.onCall,
    this.onWhatsApp,
    this.onBack,
    this.onMarkReadyForPickup,
    this.onMarkOutForDelivery,
    this.onConfirmPaymentReceived,
    this.onDenyPayment,
    this.onAssignPlatformDelivery,
    this.onConfirmDirectUpiRefund,
    this.detailsLoader,
    this.onReportCustomer,
  });

  final OrderDetails details;
  final VoidCallback? onReportCustomer;
  final Future<OrderDetails> Function()? detailsLoader;
  final Future<void> Function(String phoneE164)? onCall;
  final Future<void> Function(String phoneE164)? onWhatsApp;
  final VoidCallback? onBack;
  final Future<OrderDetails> Function(OrderDetails current)? onMarkReadyForPickup;
  final Future<OrderDetails> Function(OrderDetails current, RiderAssignment? rider)?
      onMarkOutForDelivery;
  final Future<OrderDetails> Function(OrderDetails current)?
      onConfirmPaymentReceived;
  final Future<OrderDetails> Function(OrderDetails current)? onDenyPayment;
  final Future<OrderDetails> Function(OrderDetails current)?
      onAssignPlatformDelivery;
  final Future<OrderDetails> Function(OrderDetails current)?
      onConfirmDirectUpiRefund;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late OrderDetails _details;
  late bool _awaitingConfirmedDetails;

  static const _whatsAppGreen = Color(0xFF128C7E);
  static const _whatsAppBg = Color(0xFFE8F8F5);

  @override
  void initState() {
    super.initState();
    _details = widget.details;
    _awaitingConfirmedDetails = widget.detailsLoader != null;
    unawaited(_hydrate());
  }

  Future<void> _hydrate() async {
    final loader = widget.detailsLoader;
    if (loader == null) return;
    try {
      final next = await loader();
      if (!mounted) return;
      setState(() {
        _details = next;
        _awaitingConfirmedDetails = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _awaitingConfirmedDetails = false);
      }
      // Keep the list shell if the detail fetch fails.
    }
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _launchCall() async {
    if (widget.onCall != null) {
      await widget.onCall!(_details.phoneE164);
      return;
    }
    await launchPhoneCall(
      _details.phoneE164,
      onError: (message) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      },
    );
  }

  Future<void> _launchWhatsApp() async {
    if (widget.onWhatsApp != null) {
      await widget.onWhatsApp!(_details.phoneE164);
      return;
    }
    final digits = _details.phoneE164.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse('https://wa.me/$digits');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  OrderDetails _optimisticFulfillmentStep(
    OrderDetails prior, {
    RiderAssignment? rider,
  }) {
    final advanced = prior.advanceStep(rider: rider);
    final apiStatus = prior.markReadyApiStatus ?? prior.dispatchApiStatus;
    if (apiStatus == null) return advanced;
    return advanced.copyWith(orderStatus: apiStatus, rider: rider);
  }

  OrderDetails _optimisticPaymentConfirmation(
    OrderDetails prior, {
    required bool received,
  }) {
    return prior.copyWith(
      paymentStatus: received ? 'VENDOR_PAYMENT_CONFIRMED' : 'DISPUTED',
    );
  }

  Future<void> _markReadyForPickup() async {
    if (!_details.canMarkReadyForPickup) return;
    if (widget.onMarkReadyForPickup != null) {
      final prior = _details;
      setState(() => _details = _optimisticFulfillmentStep(prior));
      try {
        final next = await widget.onMarkReadyForPickup!(prior);
        if (!mounted) return;
        setState(() => _details = next);
      } catch (error) {
        if (!mounted) return;
        setState(() => _details = prior);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
      return;
    }
    setState(() => _details = _details.advanceStep());
  }

  Future<void> _markOutForDelivery() async {
    if (!_details.canMarkOutForDelivery) return;

    RiderAssignment? rider;
    if (_details.requiresRiderAssignment) {
      rider = await showRiderAssignmentSheet(context);
      if (!mounted || rider == null) return;
    }

    if (widget.onMarkOutForDelivery != null) {
      final prior = _details;
      setState(() => _details = _optimisticFulfillmentStep(prior, rider: rider));
      try {
        final next = await widget.onMarkOutForDelivery!(prior, rider);
        if (!mounted) return;
        setState(() => _details = next);
      } catch (error) {
        if (!mounted) return;
        setState(() => _details = prior);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
      return;
    }

    setState(() => _details = _details.advanceStep(rider: rider));
  }

  Future<void> _confirmPaymentReceived() async {
    if (!_details.needsVendorPaymentConfirmation) return;
    if (widget.onConfirmPaymentReceived == null) return;
    final prior = _details;
    setState(
      () => _details = _optimisticPaymentConfirmation(prior, received: true),
    );
    try {
      final next = await widget.onConfirmPaymentReceived!(prior);
      if (!mounted) return;
      setState(() => _details = next);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment confirmed.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _details = prior);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _denyPayment() async {
    if (!_details.needsVendorPaymentConfirmation) return;
    if (widget.onDenyPayment == null) return;
    final prior = _details;
    setState(
      () => _details = _optimisticPaymentConfirmation(prior, received: false),
    );
    try {
      final next = await widget.onDenyPayment!(prior);
      if (!mounted) return;
      setState(() => _details = next);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment marked as not received.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _details = prior);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _assignPlatformDelivery() async {
    if (!_details.canAssignPlatformDelivery) return;
    if (widget.onAssignPlatformDelivery == null) return;
    try {
      final next = await widget.onAssignPlatformDelivery!(_details);
      if (!mounted) return;
      setState(() => _details = next);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _confirmDirectUpiRefund() async {
    if (!_details.canConfirmDirectUpiRefund) return;
    if (widget.onConfirmDirectUpiRefund == null) return;
    try {
      final next = await widget.onConfirmDirectUpiRefund!(_details);
      if (!mounted) return;
      setState(() => _details = next);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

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
                  r.rw(16),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('order_details_back'),
                      onPressed: _handleBack,
                      icon: Icon(
                        LucideIcons.arrowLeft,
                        size: r.sp(22),
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _details.titleLabel,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (widget.onReportCustomer != null)
                      IconButton(
                        key: const Key('order_details_report_customer'),
                        onPressed: widget.onReportCustomer,
                        tooltip: 'Report customer',
                        icon: Icon(
                          LucideIcons.flag,
                          size: r.sp(20),
                          color: AppColors.textSecondary,
                        ),
                      )
                    else
                      SizedBox(width: r.rw(48)),
                  ],
                ),
              ),
              Expanded(
                child: _awaitingConfirmedDetails
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                  padding: r.screenInsets(top: r.rh(4), bottom: r.rh(28)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_details.isPartnerFulfillment) ...[
                        Text(
                          'Platform delivery: ${_details.platformDeliveryStatus ?? 'unassigned'}'
                          '${_details.platformPartnerName == null ? '' : ' · ${_details.platformPartnerName}'}',
                          style: GoogleFonts.inter(
                            fontSize: context.r.sp(13),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (_details.canAssignPlatformDelivery)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: _assignPlatformDelivery,
                              child: const Text('Assign delivery partner'),
                            ),
                          ),
                        VGapPx(14),
                      ],
                      if (_details.canConfirmDirectUpiRefund) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton(
                            onPressed: _confirmDirectUpiRefund,
                            child: const Text('Mark UPI refund completed'),
                          ),
                        ),
                        VGapPx(14),
                      ],
                      if (_details.needsVendorPaymentConfirmation) ...[
                        _PaymentConfirmationCard(
                          details: _details,
                          onConfirmReceived: _confirmPaymentReceived,
                          onDenyPayment: _denyPayment,
                        ),
                        VGapPx(14),
                      ] else if (_details.isAwaitingCustomerPayment) ...[
                        const _AwaitingCustomerPaymentCard(),
                        VGapPx(14),
                      ],
                      _CustomerCard(
                        details: _details,
                        whatsAppGreen: _whatsAppGreen,
                        whatsAppBg: _whatsAppBg,
                        onCall: _launchCall,
                        onWhatsApp: _launchWhatsApp,
                      ),
                      VGapPx(14),
                      _ItemsCard(details: _details),
                      VGapPx(14),
                      _StatusTimelineCard(
                        details: _details,
                        timelinePending: false,
                        onMarkReady: _markReadyForPickup,
                        onMarkOutForDelivery: _markOutForDelivery,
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

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({
    required this.details,
    required this.whatsAppGreen,
    required this.whatsAppBg,
    required this.onCall,
    required this.onWhatsApp,
  });

  final OrderDetails details;
  final Color whatsAppGreen;
  final Color whatsAppBg;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return _SurfaceCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomerAvatar(
            size: r.rw(48),
            initials: details.customerInitials,
            photoUrl: details.customerPhotoUrl,
            fontSize: r.sp(15),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  details.customerName,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(6),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(10),
                    vertical: r.rh(5),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.pendingBg,
                    borderRadius: BorderRadius.circular(r.rw(8)),
                  ),
                  child: Text(
                    details.fulfillmentLabel,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
                VGapPx(6),
                Text(
                  details.customerSubtitle,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(2),
                Text(
                  details.phoneLabel,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          HGapPx(8),
          IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ContactChip(
                  key: const Key('order_details_call'),
                  label: 'Call',
                  icon: Icon(
                    LucideIcons.phone,
                    size: r.sp(13),
                    color: AppColors.textPrimary,
                  ),
                  foreground: AppColors.textPrimary,
                  background: AppColors.surface,
                  borderColor: AppColors.border,
                  onTap: onCall,
                ),
                VGapPx(8),
                _ContactChip(
                  key: const Key('order_details_whatsapp'),
                  label: 'WhatsApp',
                  icon: FaIcon(
                    FontAwesomeIcons.whatsapp,
                    size: r.sp(13),
                    color: whatsAppGreen,
                  ),
                  foreground: whatsAppGreen,
                  background: whatsAppBg,
                  borderColor: whatsAppBg,
                  onTap: onWhatsApp,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactChip extends StatelessWidget {
  const _ContactChip({
    super.key,
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final Color foreground;
  final Color background;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(r.rw(10)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(10)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(10)),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.details});

  final OrderDetails details;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: Column(
        children: [
          for (var i = 0; i < details.items.length; i++) ...[
            if (i > 0) VGapPx(12),
            _PriceRow(
              label: details.items[i].displayName,
              value: details.items[i].priceLabel,
              emphasize: true,
            ),
          ],
          VGapPx(12),
          _PriceRow(
            label: 'Taxes',
            value: details.taxesLabel,
            emphasize: false,
          ),
          VGapPx(14),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.9),
          ),
          VGapPx(14),
          _PriceRow(
            label: 'Total',
            value: details.totalLabel,
            emphasize: true,
            large: true,
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    required this.emphasize,
    this.large = false,
  });

  final String label;
  final String value;
  final bool emphasize;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = emphasize ? AppColors.textPrimary : AppColors.textSecondary;
    final size = large ? r.sp(16) : r.sp(14);

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: size,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: size,
            fontWeight: emphasize ? FontWeight.w800 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

enum _StepVisualState { completed, active, upcoming, stopped }

class _StatusTimelineCard extends StatelessWidget {
  const _StatusTimelineCard({
    required this.details,
    required this.onMarkReady,
    required this.onMarkOutForDelivery,
    this.timelinePending = false,
  });

  final OrderDetails details;
  final bool timelinePending;
  final VoidCallback onMarkReady;
  final VoidCallback onMarkOutForDelivery;

  _StepVisualState _stateFor(OrderFulfillmentStep step) {
    if (timelinePending) {
      if (step == OrderFulfillmentStep.accepted) {
        return _StepVisualState.active;
      }
      return _StepVisualState.upcoming;
    }
    final current = details.currentStep.index;
    final index = step.index;
    if (index < current) return _StepVisualState.completed;
    if (index == current) {
      if (step == OrderFulfillmentStep.delivered) {
        return _StepVisualState.completed;
      }
      return _StepVisualState.active;
    }
    return _StepVisualState.upcoming;
  }

  @override
  Widget build(BuildContext context) {
    if (details.isTerminal) {
      return _SurfaceCard(
        child: _TimelineStep(
          label: details.statusTimelineLabel,
          state: _StepVisualState.stopped,
          showConnector: false,
        ),
      );
    }

    final accepted = _stateFor(OrderFulfillmentStep.accepted);
    final preparing = _stateFor(OrderFulfillmentStep.preparing);
    final outForDelivery = _stateFor(OrderFulfillmentStep.outForDelivery);
    final delivered = _stateFor(OrderFulfillmentStep.delivered);
    final children = <Widget>[
      _TimelineStep(
        label: details.statusTimelineLabel,
        state: accepted,
        showConnector: true,
      ),
    ];
    if (details.showPreparingStep) {
      final showPrepAction = !details.isPickup ||
          details.currentStep == OrderFulfillmentStep.accepted;
      children.add(
        _TimelineStep(
          label: details.preparingStepLabel,
          state: preparing,
          showConnector: true,
          action: showPrepAction
              ? _TimelineActionButton(
                  key: const Key('mark_ready_for_pickup'),
                  label: details.markReadyActionLabel,
                  enabled: details.canMarkReadyForPickup,
                  primary: details.canMarkReadyForPickup,
                  onPressed: onMarkReady,
                )
              : null,
        ),
      );
    }
    if (details.showOutForDeliveryStep) {
      children.add(
        _TimelineStep(
          label: 'Out for Delivery',
          state: outForDelivery,
          showConnector: true,
          action: _TimelineActionButton(
            key: const Key('mark_out_for_delivery'),
            label: details.dispatchActionLabel,
            enabled: details.canMarkOutForDelivery,
            primary: details.canMarkOutForDelivery,
            onPressed: onMarkOutForDelivery,
          ),
        ),
      );
    }
    children.add(
      _TimelineStep(
        label: details.deliveredStepLabel,
        state: delivered,
        showConnector: false,
        action: details.isPickup
            ? _TimelineActionButton(
                key: const Key('mark_out_for_delivery'),
                label: details.dispatchActionLabel,
                enabled: details.canMarkOutForDelivery,
                primary: details.canMarkOutForDelivery,
                onPressed: onMarkOutForDelivery,
              )
            : null,
      ),
    );

    return _SurfaceCard(
      child: Column(children: children),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.label,
    required this.state,
    this.showConnector = false,
    this.action,
  });

  final String label;
  final _StepVisualState state;
  final bool showConnector;
  final Widget? action;

  Color get _dotColor {
    return switch (state) {
      _StepVisualState.completed => AppColors.success,
      _StepVisualState.active => AppColors.brandOrange,
      _StepVisualState.upcoming => AppColors.border,
      _StepVisualState.stopped => AppColors.textSecondary,
    };
  }

  Color get _labelColor {
    return switch (state) {
      _StepVisualState.completed => AppColors.textPrimary,
      _StepVisualState.active => AppColors.textPrimary,
      _StepVisualState.upcoming => AppColors.textMuted,
      _StepVisualState.stopped => AppColors.textPrimary,
    };
  }

  Color get _lineColor {
    return switch (state) {
      _StepVisualState.completed => AppColors.success,
      _StepVisualState.active => AppColors.brandOrange,
      _StepVisualState.upcoming => AppColors.border,
      _StepVisualState.stopped => AppColors.textSecondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isFilled = state != _StepVisualState.upcoming;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: r.rw(22),
            child: Column(
              children: [
                Container(
                  width: r.rw(14),
                  height: r.rw(14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled ? _dotColor : Colors.transparent,
                    border: Border.all(color: _dotColor, width: r.rw(2.2)),
                  ),
                ),
                if (showConnector)
                  Expanded(
                    child: Container(
                      width: r.rw(2),
                      margin: EdgeInsets.symmetric(vertical: r.rh(4)),
                      color: _lineColor,
                    ),
                  ),
              ],
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showConnector ? r.rh(18) : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      height: 1.2,
                    ),
                  ),
                  if (action != null) ...[VGapPx(12), action!],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineActionButton extends StatelessWidget {
  const _TimelineActionButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.primary,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final bool primary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    if (primary && enabled) {
      return SizedBox(
        height: r.rh(48),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brandOrange,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.rw(12)),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: r.rh(48),
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: enabled
              ? AppColors.brandOrange
              : AppColors.textMuted,
          disabledForegroundColor: AppColors.textMuted,
          side: BorderSide(
            color: enabled ? AppColors.brandOrange : AppColors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.rw(12)),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(10),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _PaymentConfirmationCard extends StatelessWidget {
  const _PaymentConfirmationCard({
    required this.details,
    required this.onConfirmReceived,
    required this.onDenyPayment,
  });

  final OrderDetails details;
  final VoidCallback onConfirmReceived;
  final VoidCallback onDenyPayment;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'PAYMENT CONFIRMATION REQUIRED',
            style: GoogleFonts.inter(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.brandOrange,
            ),
          ),
          VGapPx(10),
          Text(
            '${details.customerName} marked this order as paid via UPI.',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.35,
            ),
          ),
          VGapPx(8),
          Text(
            'Check your UPI app for ${details.totalLabel} before confirming.',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          VGapPx(16),
          SizedBox(
            height: r.rh(48),
            child: ElevatedButton(
              key: const Key('order_details_payment_received'),
              onPressed: onConfirmReceived,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.vendorDark,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.rw(12)),
                ),
              ),
              child: Text(
                'Payment Received – Proceed',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          VGapPx(8),
          SizedBox(
            height: r.rh(44),
            child: TextButton(
              key: const Key('order_details_payment_not_received'),
              onPressed: onDenyPayment,
              child: Text(
                'Payment Not Received',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AwaitingCustomerPaymentCard extends StatelessWidget {
  const _AwaitingCustomerPaymentCard();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return _SurfaceCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.clock3,
            size: r.sp(20),
            color: AppColors.brandOrange,
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Waiting for customer payment',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(4),
                Text(
                  'The customer will pay via UPI and mark payment as sent. '
                  'You can confirm once they do.',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
