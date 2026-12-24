import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dev_mirror/main.dart';
import 'package:dev_mirror/screens/connect_screen.dart';
import 'package:dev_mirror/screens/onboarding_screen.dart';
import 'package:dev_mirror/services/connection_storage_service.dart';

// The connect screen pulses forever and starts a network scan, so these tests
// pump fixed durations instead of pumpAndSettle.
const _settle = Duration(seconds: 1);

void main() {
  testWidgets('First launch shows the onboarding tour', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storageService = await ConnectionStorageService.init();

    await tester.pumpWidget(DevMirrorApp(storageService: storageService));
    await tester.pump(_settle);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(ConnectScreen), findsNothing);
    expect(find.text('Your localhost, on your phone'), findsOneWidget);
  });

  testWidgets('Skipping the tour opens the connect screen and is remembered',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storageService = await ConnectionStorageService.init();

    await tester.pumpWidget(DevMirrorApp(storageService: storageService));
    await tester.pump(_settle);

    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    // First frame starts the cross-fade, the second lets it finish
    await tester.pump();
    await tester.pump(_settle);

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(ConnectScreen), findsOneWidget);
    expect(find.text('MANUAL IP & PORT'), findsOneWidget);
    expect(storageService.hasCompletedOnboarding(), isTrue);
  });

  testWidgets('Returning users go straight to the connect screen',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'devmirror_onboarding_complete': true,
    });
    final storageService = await ConnectionStorageService.init();

    await tester.pumpWidget(DevMirrorApp(storageService: storageService));
    await tester.pump(_settle);

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(ConnectScreen), findsOneWidget);
    expect(find.text('DevMirror'), findsOneWidget);
  });
}
