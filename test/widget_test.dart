import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivr/core/theme/app_theme.dart';
import 'package:vivr/features/hub/screens/vivr_main_shell.dart';
import 'package:vivr/features/onboarding/screens/onboarding_screen.dart';

void main() {
  testWidgets('Screen 3 Onboarding renders identity step cleanly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const OnboardingScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('presence'), findsOneWidget);
    expect(find.text('Woman'), findsOneWidget);
    expect(find.text('Man'), findsOneWidget);
    expect(find.text('Non-binary'), findsOneWidget);
  });

  testWidgets('Screen 4 Discovery Hub renders spotlight and tabs cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const VivrMainShell(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Vibe Feed'), findsOneWidget);
    expect(find.text('Vibe Rooms'), findsOneWidget);
    expect(find.text('Enter Vibe Room'), findsOneWidget);
    expect(find.textContaining('Aanya, 22'), findsOneWidget);
  });
}
