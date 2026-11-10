import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/delivery_contacts_provider.dart';
import '../domain/rider_assignment.dart';
import '../domain/vendor_delivery_contact.dart';

Future<RiderAssignment?> showRiderAssignmentSheet(BuildContext context) {
  return showModalBottomSheet<RiderAssignment>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => const ProviderScope(child: RiderAssignmentSheet()),
  );
}

class RiderAssignmentSheet extends ConsumerStatefulWidget {
  const RiderAssignmentSheet({super.key});

  @override
  ConsumerState<RiderAssignmentSheet> createState() =>
      _RiderAssignmentSheetState();
}

class _RiderAssignmentSheetState extends ConsumerState<RiderAssignmentSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _nameError;
  String? _phoneError;
  String? _selectedContactId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _applyContact(VendorDeliveryContact? contact) {
    if (contact == null) {
      _nameController.clear();
      _phoneController.clear();
      return;
    }
    _nameController.text = contact.name;
    _phoneController.text = contact.phone;
  }

  void _dispatch() {
    final name = _nameController.text.trim();
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');

    final nameError = name.isEmpty ? 'Enter rider name' : null;
    final phoneError = digits.length != 10
        ? 'Enter a valid 10-digit mobile number'
        : null;

    if (nameError != null || phoneError != null) {
      setState(() {
        _nameError = nameError;
        _phoneError = phoneError;
      });
      return;
    }

    Navigator.of(
      context,
    ).pop(RiderAssignment(name: name, contactNumber: digits));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final contactsAsync = ref.watch(deliveryContactsProvider);
    final contacts = contactsAsync.asData?.value ?? const <VendorDeliveryContact>[];

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        key: const Key('rider_assignment_sheet'),
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(r.rw(24))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: r.screenInsets(top: r.rh(28), bottom: r.rh(20)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Who is delivering this order?',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(22),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                VGapPx(8),
                Text(
                  'Shared with the customer for live tracking',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                    height: 1.35,
                  ),
                ),
                VGapPx(28),
                if (contacts.isNotEmpty) ...[
                  _LabeledField(
                    label: 'SAVED DELIVERY PARTNER',
                    child: DropdownButtonFormField<String>(
                      key: const Key('rider_saved_contact_dropdown'),
                      value: _selectedContactId,
                      decoration: _fieldDecoration(
                        r,
                        hintText: 'Select or enter new',
                        hasError: false,
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('Enter new partner'),
                        ),
                        for (final contact in contacts)
                          DropdownMenuItem<String>(
                            value: contact.id,
                            child: Text('${contact.name} · ${contact.phone}'),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedContactId = value);
                        if (value == null) {
                          _applyContact(null);
                          return;
                        }
                        final contact = contacts.firstWhere(
                          (entry) => entry.id == value,
                        );
                        _applyContact(contact);
                      },
                    ),
                  ),
                  VGapPx(18),
                ],
                _LabeledField(
                  label: 'RIDER NAME',
                  errorText: _nameError,
                  child: TextField(
                    key: const Key('rider_name_field'),
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    onChanged: (_) {
                      if (_nameError != null) {
                        setState(() => _nameError = null);
                      }
                    },
                    decoration: _fieldDecoration(
                      r,
                      hintText: 'Aman Kumar',
                      hasError: _nameError != null,
                    ),
                  ),
                ),
                VGapPx(18),
                _LabeledField(
                  label: 'RIDER CONTACT NUMBER',
                  errorText: _phoneError,
                  child: TextField(
                    key: const Key('rider_contact_field'),
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _dispatch(),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                      _PhoneNumberFormatter(),
                    ],
                    onChanged: (_) {
                      if (_phoneError != null) {
                        setState(() => _phoneError = null);
                      }
                    },
                    decoration: _fieldDecoration(
                      r,
                      hintText: '98111 22334',
                      hasError: _phoneError != null,
                    ),
                  ),
                ),
                VGapPx(28),
                SizedBox(
                  height: r.rh(54),
                  child: ElevatedButton(
                    key: const Key('dispatch_order_button'),
                    onPressed: _dispatch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.rw(14)),
                      ),
                    ),
                    child: Text(
                      'Dispatch Order',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(
    AppResponsive r, {
    required String hintText,
    required bool hasError,
  }) {
    final borderColor = hasError ? AppColors.error : AppColors.inputBorder;
    final focusedColor = hasError ? AppColors.error : AppColors.vendorDark;

    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.inter(
        fontSize: r.sp(16),
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: EdgeInsets.symmetric(
        horizontal: r.rw(16),
        vertical: r.rh(16),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r.rw(12)),
        borderSide: BorderSide(color: borderColor, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r.rw(12)),
        borderSide: BorderSide(color: focusedColor, width: 1.5),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
    this.errorText,
  });

  final String label;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(8),
        child,
        if (errorText != null) ...[
          VGapPx(6),
          Text(
            errorText!,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w500,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 10 ? digits.substring(0, 10) : digits;

    final buffer = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i == 5) buffer.write(' ');
      buffer.write(limited[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
