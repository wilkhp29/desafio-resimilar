import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/presentation/shared/widgets.dart';

void main() {
  testWidgets('moves the top-tab selection marker between items', (
    tester,
  ) async {
    var index = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: PillTabs(
              labels: const ['Geral', 'Indicadores'],
              icons: const [Icons.person, Icons.bar_chart],
              index: index,
              onChanged: (value) => setState(() => index = value),
            ),
          ),
        ),
      ),
    );
    final marker = find.byKey(const ValueKey('top-tab-selection'));
    final start = tester.getCenter(marker);
    final target = tester.getCenter(find.bySemanticsLabel('Indicadores')).dx;
    await tester.tap(find.bySemanticsLabel('Indicadores'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final middle = tester.getCenter(marker);
    expect(middle.dx, greaterThan(start.dx));
    expect(middle.dx, lessThan(target));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(tester.getCenter(marker).dx, closeTo(target, 1));
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Indicadores').first)
          .flagsCollection
          .isSelected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('switches tabs while retaining every tab subtree', (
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
                    children: const [Text('aba-0'), Text('aba-1')],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('aba-0'), findsOneWidget);
    expect(find.text('aba-1'), findsOneWidget);
    await tester.tap(find.text('Trocar aba'));
    await tester.pump();
    expect(find.byType(AnimatedOpacity), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('aba-1'), findsOneWidget);
  });

  testWidgets('honors Android reduce-motion preference', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(
            body: TabContentTransition(
              index: 0,
              children: [Text('aba'), SizedBox.shrink()],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
