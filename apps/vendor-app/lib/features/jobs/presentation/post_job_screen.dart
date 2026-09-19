import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/vendor_jobs_repository.dart';

final vendorJobsRepositoryProvider = Provider<VendorJobsRepository>((ref) {
  return VendorJobsRepository(ref.watch(apiClientProvider));
});

const _employmentTypes = [
  'Full-time',
  'Part-time',
  'Contract',
  'Freelance',
  'Internship',
  'Temporary',
];

class PostJobScreen extends ConsumerStatefulWidget {
  const PostJobScreen({super.key});

  @override
  ConsumerState<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends ConsumerState<PostJobScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _salaryMinController = TextEditingController();
  final _salaryMaxController = TextEditingController();
  final _locationController = TextEditingController();
  String _employmentType = _employmentTypes.first;
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _salaryMinController.dispose();
    _salaryMaxController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.length < 3) {
      _showMessage('Enter a job title');
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref.read(vendorJobsRepositoryProvider).createJob(
        title: title,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        employmentType: _employmentType,
        salaryMinMinor: _parseSalaryMinor(_salaryMinController.text),
        salaryMaxMinor: _parseSalaryMinor(_salaryMaxController.text),
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      _showMessage('Could not post job. Try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  int? _parseSalaryMinor(String raw) {
    final value = int.tryParse(raw.trim());
    if (value == null || value <= 0) return null;
    return value * 100;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: r.sp(20)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Post a Job',
          style: GoogleFonts.inter(
            fontSize: r.sp(18),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: r.screenInsets(top: r.rh(16), bottom: r.rh(24)),
        children: [
          _Field(
            label: 'Job title',
            controller: _titleController,
            hint: 'e.g. Shop helper',
          ),
          VGapPx(14),
          _Field(
            label: 'Description',
            controller: _descriptionController,
            hint: 'Role details and requirements',
            maxLines: 4,
          ),
          VGapPx(14),
          _EmploymentTypeField(
            value: _employmentType,
            onChanged: (value) => _employmentType = value,
          ),
          VGapPx(14),
          _Field(
            label: 'Salary min (₹/month)',
            controller: _salaryMinController,
            hint: '8000',
            keyboardType: TextInputType.number,
          ),
          VGapPx(14),
          _Field(
            label: 'Salary max (₹/month)',
            controller: _salaryMaxController,
            hint: '15000',
            keyboardType: TextInputType.number,
          ),
          VGapPx(14),
          _Field(
            label: 'Location',
            controller: _locationController,
            hint: 'Shop locality or area',
          ),
          VGapPx(24),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: Size(double.infinity, r.rh(50)),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Publish job',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmploymentTypeField extends StatelessWidget {
  const _EmploymentTypeField({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Employment type',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        VGapPx(8),
        DropdownButtonFormField<String>(
          key: const Key('employment_type'),
          initialValue: value,
          isExpanded: true,
          items: [
            for (final type in _employmentTypes)
              DropdownMenuItem(value: type, child: Text(type)),
          ],
          onChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        VGapPx(8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ],
    );
  }
}
