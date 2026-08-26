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
import '../../messages/domain/message_thread.dart';
import '../../messages/presentation/conversation_screen.dart';
import '../../messages/presentation/messages_screen.dart';
import '../domain/new_order_request.dart';
import '../domain/payment_claim.dart';
import 'payment_claimed_screen.dart';

class NewOrderRequestScreen extends StatefulWidget {
  const NewOrderRequestScreen({
    super.key,
    this.request = NewOrderRequest.preview,
    this.onReject,
    this.onAccept,
    this.onCall,
    this.onChat,
    this.onWhatsApp,
  });

  final NewOrderRequest request;
  final VoidCallback? onReject;
  final VoidCallback? onAccept;
  final Future<void> Function(String phoneE164)? onCall;
  final Future<void> Function(NewOrderRequest request)? onChat;
  final Future<void> Function(String phoneE164)? onWhatsApp;

  @override
  State<NewOrderRequestScreen> createState() => _NewOrderRequestScreenState();
}

class _NewOrderRequestScreenState extends State<NewOrderRequestScreen> {
  late Duration _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.request.acceptWindow;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remaining.inSeconds <= 0) {
        _timer?.cancel();
        return;
      }
      setState(() {
        _remaining -= const Duration(seconds: 1);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerLabel {
    final minutes = _remaining.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _handleAccept() {
    if (widget.onAccept != null) {
      widget.onAccept!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentClaimedScreen(
          claim: PaymentClaim.fromOrderRequest(widget.request),
        ),
      ),
    );
  }

  Future<void> _launchCall() async {
    final phone = widget.request.phoneE164;
    if (widget.onCall != null) {
      await widget.onCall!(phone);
      return;
    }
    await launchPhoneCall(
      phone,
      onError: (message) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      },
    );
  }

  Future<void> _launchWhatsApp() async {
    final phone = widget.request.phoneE164;
    if (widget.onWhatsApp != null) {
      await widget.onWhatsApp!(phone);
      return;
    }
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse('https://wa.me/$digits');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openChat() async {
    final request = widget.request;
    if (widget.onChat != null) {
      await widget.onChat!(request);
      return;
    }

    final threadId = request.chatThreadId;
    final threads = MessageThreadPreviewData.threads;
    final matching = threadId == null
        ? <MessageThread>[]
        : threads.where((thread) => thread.id == threadId).toList();

    if (!mounted) return;

    if (matching.isNotEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ConversationScreen(thread: matching.first),
        ),
      );
      return;
    }

    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MessagesScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final request = widget.request;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.vendorDark,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: r.screenInsets(top: r.rh(8), bottom: r.rh(18)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'NEW ORDER REQUEST',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.brandOrange,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(14),
                        vertical: r.rh(8),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandOrange,
                        borderRadius: BorderRadius.circular(r.rw(999)),
                      ),
                      child: Text(
                        _timerLabel,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(r.rw(28)),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: r.screenInsets(
                            top: r.rh(28),
                            bottom: r.rh(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _CustomerHeader(request: request),
                              VGapPx(16),
                              _ContactActions(
                                onCall: _launchCall,
                                onChat: _openChat,
                                onWhatsApp: _launchWhatsApp,
                              ),
                              VGapPx(22),
                              _OrderSummaryCard(request: request),
                              VGapPx(22),
                              _DeliveryAddress(
                                address: request.deliveryAddress,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: r.screenInsets(top: r.rh(8), bottom: r.rh(16)),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: r.buttonHeight,
                                child: OutlinedButton(
                                  key: const Key('reject_order_button'),
                                  onPressed: widget.onReject ?? () {},
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.textSecondary,
                                    side: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        r.rw(14),
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'Reject',
                                    style: GoogleFonts.inter(
                                      fontSize: r.sp(15),
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            HGapPx(12),
                            Expanded(
                              flex: 3,
                              child: SizedBox(
                                height: r.buttonHeight,
                                child: ElevatedButton(
                                  key: const Key('accept_order_button'),
                                  onPressed: _handleAccept,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brandOrange,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        r.rw(14),
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'Accept Order',
                                    style: GoogleFonts.inter(
                                      fontSize: r.sp(15),
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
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
          ],
        ),
      ),
    );
  }
}

class _CustomerHeader extends StatelessWidget {
  const _CustomerHeader({required this.request});

  final NewOrderRequest request;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomerAvatar(
          size: r.rw(48),
          initials: request.customerInitials,
          photoUrl: request.customerPhotoUrl,
          fontSize: r.sp(15),
        ),
        HGapPx(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                request.customerName,
                style: GoogleFonts.inter(
                  fontSize: r.sp(18),
                  fontWeight: FontWeight.w700,
                  color: AppColors.vendorDark,
                ),
              ),
              VGapPx(4),
              Text(
                request.distanceLabel,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              VGapPx(2),
              Text(
                request.phoneLabel,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Text(
          request.totalLabel,
          style: GoogleFonts.inter(
            fontSize: r.sp(22),
            fontWeight: FontWeight.w800,
            color: AppColors.vendorDark,
          ),
        ),
      ],
    );
  }
}

class _ContactActions extends StatelessWidget {
  const _ContactActions({
    required this.onCall,
    required this.onChat,
    required this.onWhatsApp,
  });

  static const _whatsAppGreen = Color(0xFF128C7E);
  static const _whatsAppBg = Color(0xFFE8F8F5);

  final VoidCallback onCall;
  final VoidCallback onChat;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: _ContactActionButton(
            key: const Key('new_order_call'),
            label: 'Call',
            icon: Icon(
              LucideIcons.phone,
              size: r.sp(15),
              color: AppColors.success,
            ),
            color: AppColors.success,
            background: AppColors.successBg,
            onTap: onCall,
          ),
        ),
        HGapPx(8),
        Expanded(
          child: _ContactActionButton(
            key: const Key('new_order_chat'),
            label: 'Chat',
            icon: Icon(
              LucideIcons.messageCircle,
              size: r.sp(15),
              color: AppColors.info,
            ),
            color: AppColors.info,
            background: AppColors.infoBg,
            onTap: onChat,
          ),
        ),
        HGapPx(8),
        Expanded(
          child: _ContactActionButton(
            key: const Key('new_order_whatsapp'),
            label: 'WhatsApp',
            icon: FaIcon(
              FontAwesomeIcons.whatsapp,
              size: r.sp(15),
              color: _whatsAppGreen,
            ),
            color: _whatsAppGreen,
            background: _whatsAppBg,
            onTap: onWhatsApp,
          ),
        ),
      ],
    );
  }
}

class _ContactActionButton extends StatelessWidget {
  const _ContactActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(r.rw(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(12)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(6),
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(12)),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              HGapPx(6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                    color: color,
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

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({required this.request});

  final NewOrderRequest request;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), r.rh(14)),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F8),
        borderRadius: BorderRadius.circular(r.rw(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ORDER SUMMARY',
            style: GoogleFonts.inter(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(14),
          for (var i = 0; i < request.items.length; i++) ...[
            if (i > 0) VGapPx(12),
            _SummaryRow(
              label: request.items[i].displayName,
              value: request.items[i].priceLabel,
              emphasize: true,
            ),
          ],
          VGapPx(14),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.9),
          ),
          VGapPx(12),
          _SummaryRow(
            label: 'Taxes & charges',
            value: request.taxesLabel,
            emphasize: false,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.emphasize,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = emphasize ? AppColors.vendorDark : AppColors.textSecondary;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: emphasize ? FontWeight.w600 : FontWeight.w500,
              color: color,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DeliveryAddress extends StatelessWidget {
  const _DeliveryAddress({required this.address});

  final String address;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: r.rw(28),
          height: r.rw(28),
          decoration: BoxDecoration(
            color: AppColors.pendingBg,
            borderRadius: BorderRadius.circular(r.rw(8)),
          ),
          child: Icon(
            LucideIcons.mapPin,
            size: r.sp(14),
            color: AppColors.brandOrange,
          ),
        ),
        HGapPx(10),
        Expanded(
          child: Text(
            address,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
