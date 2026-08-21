import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../data/jobs_mock_data.dart';
import '../data/jobs_models.dart';
import 'widgets/job_cards.dart';

class JobsNearYouScreen extends StatelessWidget {
  const JobsNearYouScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: r.headerPadding(),
              child: Row(
                children: [
                  AppBackButton(onPressed: () => context.pop()),
                  SizedBox(width: r.headerBackGap),
                  Expanded(
                    child: Text(
                      'Jobs Near You',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(16),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(bottom: r.rh(24)),
                itemCount: JobsMockData.listings.length,
                separatorBuilder: (_, _) => VGapPx(12),
                itemBuilder: (context, index) {
                  final job = JobsMockData.listings[index];
                  return JobListingCard(
                    job: job,
                    onApply: () {
                      final message = job.applyAction == JobApplyAction.applyNow
                          ? 'Application submitted for ${job.title}'
                          : 'Opening WhatsApp for ${job.title}';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(message)),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
