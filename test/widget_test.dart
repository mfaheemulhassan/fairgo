import 'package:fairgo/core/theme/app_theme.dart';
import 'package:fairgo/core/widgets/fairgo_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FairGoLogo renders wordmark cleanly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Center(
            child: FairGoLogo(size: 48, showWordmark: true),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.route_rounded), findsOneWidget);
  });
}
