import 'package:customer_app/features/jobs/data/jobs_models.dart';
import 'package:customer_app/features/jobs/presentation/widgets/job_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

JobListing listing({required bool isSponsored}) {
  return JobListing(
    id: 'job-1',
    title: 'Store helper',
    subtitle: 'Kirana · Bhopal',
    salaryLabel: '₹12,000 / month',
    distance: '1.2 km',
    icon: Icons.work_outline,
    iconColor: Colors.blue,
    iconBgColor: Colors.blue.shade50,
    applyAction: JobApplyAction.applyNow,
    isSponsored: isSponsored,
    adId: isSponsored ? 'ad-1' : null,
  );
}

void main() {
  testWidgets('shows a Sponsored badge on boosted jobs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JobListingCard(job: listing(isSponsored: true), onApply: () {}),
        ),
      ),
    );

    expect(find.byKey(const Key('job_sponsored_badge')), findsOneWidget);
    expect(find.text('Sponsored'), findsOneWidget);
  });

  testWidgets('hides the Sponsored badge on organic jobs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JobListingCard(
            job: listing(isSponsored: false),
            onApply: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('job_sponsored_badge')), findsNothing);
    expect(find.text('Sponsored'), findsNothing);
  });
}
