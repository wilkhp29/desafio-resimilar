import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/presentation/auth/widgets/otp_code_input.dart';

void main() {
  testWidgets('renders one square per OTP digit and filters input', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    tester.view.physicalSize = const Size(1179, 300);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: OtpCodeInput(
                controller: controller,
                focusNode: focusNode,
                length: 6,
                onChanged: () => setState(() {}),
                onSubmitted: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(DecoratedBox), findsNWidgets(6));
    await expectLater(
      find.byType(OtpCodeInput),
      matchesGoldenFile('goldens/otp_code_input.png'),
    );
    await tester.enterText(find.byType(TextField), '12a34567');
    await tester.pump();

    expect(controller.text, '123456');
    for (final digit in '123456'.split('')) {
      expect(find.text(digit), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('shrinks the boxes to fit a narrow phone layout', (tester) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    tester.view.physicalSize = const Size(960, 600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: OtpCodeInput(
              controller: controller,
              focusNode: focusNode,
              length: 6,
              onChanged: () {},
              onSubmitted: () {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(DecoratedBox), findsNWidgets(6));
  });
}
