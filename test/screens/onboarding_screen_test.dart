import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_mirror/screens/help_screen.dart';
import 'package:dev_mirror/screens/onboarding_screen.dart';
import 'package:dev_mirror/theme/app_theme.dart';

const _pageTitles = [
  'Your localhost, on your phone',
  'Start your dev server on the network',
  'Tap the server DevMirror finds',
  'Other ways to connect',
  'Ready when your server is',
];

/// Stops the looping illustration animation so pumpAndSettle can settle
void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> _pumpTour(
  WidgetTester tester, {
  required VoidCallback onFinish,
  ThemeData? theme,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.darkTheme,
      home: OnboardingScreen(onFinish: onFinish),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

Future<void> _simulateSystemBack(WidgetTester tester) async {
  final message = const JSONMethodCodec()
      .encodeMethodCall(const MethodCall('popRoute'));
  await tester.binding.defaultBinaryMessenger
      .handlePlatformMessage('flutter/navigation', message, (_) {});
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Next walks through every page and Get started finishes once',
      (tester) async {
    _reduceMotion(tester);
    var finishCount = 0;
    await _pumpTour(tester, onFinish: () => finishCount++);

    for (var i = 0; i < _pageTitles.length; i++) {
      expect(find.text(_pageTitles[i]), findsOneWidget);
      if (i < _pageTitles.length - 1) {
        expect(find.text('Next'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('onboarding-next')));
        await tester.pumpAndSettle();
      }
    }

    // Last page: Skip is hidden and the button reads "Get started"
    expect(find.byKey(const ValueKey('onboarding-skip')).hitTestable(),
        findsNothing);
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(finishCount, 1);
  });

  testWidgets('Skip finishes the tour from the first page', (tester) async {
    _reduceMotion(tester);
    var finishCount = 0;
    await _pumpTour(tester, onFinish: () => finishCount++);

    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    await tester.pumpAndSettle();
    expect(finishCount, 1);
  });

  testWidgets('Back button and system back return to the previous page',
      (tester) async {
    _reduceMotion(tester);
    await _pumpTour(tester, onFinish: () {});

    expect(find.byKey(const ValueKey('onboarding-back')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text(_pageTitles[2]), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-back')));
    await tester.pumpAndSettle();
    expect(find.text(_pageTitles[1]), findsOneWidget);

    await _simulateSystemBack(tester);
    expect(find.text(_pageTitles[0]), findsOneWidget);
  });

  testWidgets('Swiping changes pages with animations enabled', (tester) async {
    // The illustration loops forever, so pump fixed times instead of settling
    await _pumpTour(tester, onFinish: () {}, settle: false);
    await tester.pump();

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(_pageTitles[1]), findsOneWidget);
  });

  testWidgets('Every page fits a small screen with large text in light mode',
      (tester) async {
    _reduceMotion(tester);
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pumpTour(tester, onFinish: () {}, theme: AppTheme.lightTheme);

    for (var i = 0; i < _pageTitles.length - 1; i++) {
      await tester.tap(find.byKey(const ValueKey('onboarding-next')));
      await tester.pumpAndSettle();
    }
    expect(find.text(_pageTitles.last), findsOneWidget);
    // Layout overflows would have been reported as test failures above
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tour can be replayed from the help screen', (tester) async {
    _reduceMotion(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const HelpScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('replay-tour')));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HelpScreen), findsOneWidget);
  });
}
