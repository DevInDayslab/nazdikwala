import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../orders/application/delivery_contacts_provider.dart';
import '../../orders/domain/vendor_delivery_contact.dart';

/// Saved delivery partners for self-delivery (vendor web parity).
class StoreRidersScreen extends ConsumerStatefulWidget {
  const StoreRidersScreen({super.key});

  @override
  ConsumerState<StoreRidersScreen> createState() => _StoreRidersScreenState();
}

class _StoreRidersScreenState extends ConsumerState<StoreRidersScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _editingId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _nameController.addListener(_onFormChanged);
    _phoneController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_onFormChanged)
      ..dispose();
    _phoneController
      ..removeListener(_onFormChanged)
      ..dispose();
    super.dispose();
  }

  String get _phoneDigits =>
      _phoneController.text.replaceAll(RegExp(r'\D'), '');

  bool get _canSave =>
      !_saving &&
      _nameController.text.trim().isNotEmpty &&
      _phoneDigits.length == 10 &&
      AppConfig.useApi;

  void _resetForm() {
    _editingId = null;
    _nameController.clear();
    _phoneController.clear();
    setState(() {});
  }

  void _startEdit(VendorDeliveryContact rider) {
    setState(() {
      _editingId = rider.id;
      _nameController.text = rider.name;
      _phoneController.text = rider.phone;
    });
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final name = _nameController.text.trim();
    final phone = _phoneDigits;
    setState(() => _saving = true);
    try {
      final editingId = _editingId;
      if (editingId != null) {
        await updateDeliveryContact(
          ref,
          contactId: editingId,
          name: name,
          phone: phone,
        );
      } else {
        await createDeliveryContact(ref, name: name, phone: phone);
      }
      if (!mounted) return;
      _resetForm();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(editingId != null ? 'Rider updated' : 'Rider added'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete(VendorDeliveryContact rider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete rider?'),
        content: Text('${rider.name} will be removed from saved riders.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('store_riders_delete_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await deleteDeliveryContact(ref, rider.id);
      if (_editingId == rider.id) _resetForm();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rider deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final ridersAsync = ref.watch(deliveryContactsProvider);
    final isEditing = _editingId != null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('store_riders_back'),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        LucideIcons.arrowLeft,
                        size: r.sp(22),
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Riders',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(20),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenInsets(top: r.rh(4), bottom: r.rh(24)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Saved delivery partners for self-delivery. Assign them when marking an order out for delivery.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      VGapPx(20),
                      Text(
                        isEditing ? 'EDIT RIDER' : 'ADD RIDER',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(12),
                      _RiderField(
                        fieldKey: const Key('store_riders_name_field'),
                        label: 'RIDER NAME',
                        controller: _nameController,
                        hintText: 'Rider name',
                        textInputAction: TextInputAction.next,
                      ),
                      VGapPx(12),
                      _RiderField(
                        fieldKey: const Key('store_riders_phone_field'),
                        label: 'MOBILE',
                        controller: _phoneController,
                        hintText: '10-digit mobile',
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                      ),
                      VGapPx(16),
                      SizedBox(
                        height: r.buttonHeight,
                        width: double.infinity,
                        child: ElevatedButton(
                          key: const Key('store_riders_save_button'),
                          onPressed: _canSave ? _save : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandOrange,
                            disabledBackgroundColor: AppColors.brandOrange
                                .withValues(alpha: 0.45),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.rw(14)),
                            ),
                          ),
                          child: Text(
                            _saving
                                ? 'Saving…'
                                : isEditing
                                ? 'Save changes'
                                : 'Add rider',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(16),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if (isEditing) ...[
                        VGapPx(10),
                        TextButton(
                          key: const Key('store_riders_cancel_edit'),
                          onPressed: _resetForm,
                          child: Text(
                            'Cancel edit',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      VGapPx(24),
                      Text(
                        'SAVED RIDERS',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(12),
                      ridersAsync.when(
                        skipLoadingOnReload: true,
                        loading: () => const SkeletonListBody(
                          itemCount: 3,
                          showAvatar: false,
                          shrinkWrap: true,
                        ),
                        error: (error, _) => Text(
                          error.toString(),
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            color: AppColors.error,
                          ),
                        ),
                        data: (riders) {
                          if (riders.isEmpty) {
                            return Text(
                              'No riders saved yet.',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(14),
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (var i = 0; i < riders.length; i++) ...[
                                if (i > 0) VGapPx(10),
                                _RiderListTile(
                                  rider: riders[i],
                                  onEdit: () => _startEdit(riders[i]),
                                  onDelete: () => _confirmDelete(riders[i]),
                                ),
                              ],
                            ],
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

class _RiderField extends StatelessWidget {
  const _RiderField({
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.hintText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;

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
            letterSpacing: 0.5,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(8),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          style: GoogleFonts.inter(
            fontSize: r.sp(15),
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: GoogleFonts.inter(
              fontSize: r.sp(15),
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(14),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(14)),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(14)),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(14)),
              borderSide: const BorderSide(
                color: AppColors.brandOrange,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RiderListTile extends StatelessWidget {
  const _RiderListTile({
    required this.rider,
    required this.onEdit,
    required this.onDelete,
  });

  final VendorDeliveryContact rider;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: r.rw(40),
                height: r.rw(40),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(r.rw(10)),
                ),
                child: Icon(
                  LucideIcons.bike,
                  size: r.sp(18),
                  color: const Color(0xFF2563EB),
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rider.name,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      rider.phone,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          VGapPx(12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: Key('store_riders_edit_${rider.id}'),
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.rw(12)),
                    ),
                    padding: EdgeInsets.symmetric(vertical: r.rh(12)),
                  ),
                  child: Text(
                    'Edit',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              HGapPx(8),
              Expanded(
                child: OutlinedButton(
                  key: Key('store_riders_delete_${rider.id}'),
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.rw(12)),
                    ),
                    padding: EdgeInsets.symmetric(vertical: r.rh(12)),
                  ),
                  child: Text(
                    'Delete',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
