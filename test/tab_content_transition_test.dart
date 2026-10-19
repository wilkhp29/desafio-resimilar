import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/presentation/shared/widgets.dart';

void main() {
  testWidgets('switches tab content through an animated switcher', (
    tester,
  ) async {
    var index = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => setState(() => index = 1),
                  child: const Text('Trocar aba'),
                ),
                Expanded(
                  child: TabContentTransition(
                    index: index,
                    child: Text('aba-$index'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('aba-0'), findsOneWidget);
    await tester.tap(find.text('Trocar aba'));
    await tester.pump();
    expect(find.byType(AnimatedSwitcher), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('aba-1'), findsOneWidget);
  });

  testWidgets('honors Android reduce-motion preference', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(
            body: TabContentTransition(index: 0, child: Text('aba')),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
