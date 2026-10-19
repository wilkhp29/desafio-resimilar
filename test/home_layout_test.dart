import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:resimilar_challenge/core/network/api_client.dart';
import 'package:resimilar_challenge/core/session/session_store.dart';
import 'package:resimilar_challenge/data/local/local_database.dart';
import 'package:resimilar_challenge/data/repositories/resimilar_repository.dart';
import 'package:resimilar_challenge/presentation/home/home_screen.dart';

class _MemoryDatabase extends LocalDatabase {
  @override
  Future<List<Map<String, dynamic>>> queuedChanges() async => [];

  @override
  Future<Map<String, dynamic>?> readCatalog() async => null;

  @override
  Future<List<Map<String, dynamic>>> readAnswers() async => [];

  @override
  Future<void> clearSuggestion() async {}
}

class _HomeRepository extends ResimilarRepository {
  _HomeRepository() : super(ApiClient(), SessionStore(), _MemoryDatabase());

  @override
  Stream<List<ConnectivityResult>> get connectivityChanges => Stream.empty();

  @override
  Future<Map<String, dynamic>> state() async => {
    'state': 'wait_next_round',
    'next_round_at': '2026-10-20T12:00:00Z',
  };

  @override
  Future<Map<String, dynamic>> config() async => {
    'min_app_version': '1.0.0',
    'text_scale_limit': 1.3,
    'reasons': {'min_selected': 1},
  };

  @override
  Future<Map<String, dynamic>> me() async => {
    'id': 'test',
    'name': 'Helena',
    'age': 32,
    'profession': 'Designer',
    'bio': '',
    'published': true,
    'photos': [],
  };

  @override
  Future<Map<String, dynamic>> catalog() async => {
    'version': 1,
    'categories': [],
    'items': [],
  };

  @override
  Future<List<Map<String, dynamic>>> answers() async => [];
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    final phosphorFont =
        FontLoader('packages/phosphoricons_flutter/PhosphorRegular')..addFont(
          rootBundle.load(
            'packages/phosphoricons_flutter/lib/fonts/Phosphor.ttf',
          ),
        );
    await phosphorFont.load();
  });

  testWidgets('keeps the bottom navigation anchored to the screen bottom', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1125, 2700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: HomeScreen(repository: _HomeRepository(), onLoggedOut: () {}),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    final navTarget = tester.getRect(find.bySemanticsLabel('Encontrar'));
    expect(navTarget.width, greaterThanOrEqualTo(48));
    expect(navTarget.height, greaterThanOrEqualTo(48));
    expect(navTarget.bottom, greaterThan(850));
  });

  testWidgets('keeps navigation touch targets visible at larger text scale', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          home: HomeScreen(repository: _HomeRepository(), onLoggedOut: () {}),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    final navTarget = tester.getRect(find.bySemanticsLabel('Encontrar'));
    final navigation = tester.getRect(
      find.byKey(const ValueKey('main-bottom-navigation')),
    );
    expect(navTarget.width, greaterThanOrEqualTo(48));
    expect(navTarget.height, greaterThanOrEqualTo(48));
    expect(navTarget.bottom, lessThanOrEqualTo(navigation.bottom));
    expect(navigation.bottom, 812);
  });

  testWidgets('updates the selected icon and animates main tab changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: HomeScreen(repository: _HomeRepository(), onLoggedOut: () {}),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.bySemanticsLabel('Cartas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    final selectedTab = tester.widget<Semantics>(
      find.bySemanticsLabel('Cartas'),
    );
    final fade = tester.widget<FadeTransition>(
      find.byKey(const ValueKey('main-content-transition')),
    );
    expect(selectedTab.properties.selected, isTrue);
    expect(fade.opacity.value, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));

    await tester.pump(const Duration(milliseconds: 250));
    expect(fade.opacity.value, 1);
    expect(find.text('Cartas'), findsOneWidget);
  });

  testWidgets('respects reduce motion when switching main tabs', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: HomeScreen(repository: _HomeRepository(), onLoggedOut: () {}),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.bySemanticsLabel('Cartas'));
    await tester.pump();

    final fade = tester.widget<FadeTransition>(
      find.byKey(const ValueKey('main-content-transition')),
    );
    final notch = tester.widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byKey(const ValueKey('main-bottom-navigation')),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(fade.opacity.value, 1);
    expect(notch.duration, Duration.zero);
  });

  testWidgets('renders the bottom tab bar across phone tablet and desktop', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final viewports = [
      (name: 'phone', size: const Size(375, 812)),
      (name: 'tablet', size: const Size(768, 1024)),
      (name: 'desktop', size: const Size(1440, 900)),
    ];

    for (final viewport in viewports) {
      tester.view.physicalSize = viewport.size;
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(repository: _HomeRepository(), onLoggedOut: () {}),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await expectLater(
        find.byKey(const ValueKey('main-bottom-navigation')),
        matchesGoldenFile('goldens/home_tabs_${viewport.name}_find.png'),
      );
      await tester.tap(find.bySemanticsLabel('Meu perfil'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await expectLater(
        find.byKey(const ValueKey('main-bottom-navigation')),
        matchesGoldenFile('goldens/home_tabs_${viewport.name}_profile.png'),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
