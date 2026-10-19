import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
  testWidgets('keeps the bottom navigation anchored to the screen bottom', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1125, 2700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(repository: _HomeRepository(), onLoggedOut: () {}),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    final navLabel = tester.getRect(find.text('Encontrar'));
    expect(navLabel.width, lessThanOrEqualTo(54));
    expect(navLabel.height, greaterThan(0));
    expect(navLabel.height, lessThan(20));
    expect(navLabel.bottom, greaterThan(850));
  });

  testWidgets('keeps wrapped navigation labels visible at larger text scale', (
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

    final navLabel = tester.getRect(find.text('Encontrar'));
    final navigation = tester.getRect(
      find.byKey(const ValueKey('main-bottom-navigation')),
    );
    expect(navLabel.height, greaterThan(0));
    expect(navLabel.height, lessThan(24));
    expect(navLabel.bottom, lessThanOrEqualTo(navigation.bottom));
    expect(navigation.bottom, 812);
  });
}
