import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:resimilar_challenge/core/design/app_theme.dart';
import 'package:resimilar_challenge/core/network/api_client.dart';
import 'package:resimilar_challenge/core/session/session_store.dart';
import 'package:resimilar_challenge/data/local/local_database.dart';
import 'package:resimilar_challenge/data/repositories/resimilar_repository.dart';
import 'package:resimilar_challenge/presentation/home/home_screen.dart';
import 'package:resimilar_challenge/presentation/auth/auth_screen.dart';
import 'package:resimilar_challenge/presentation/shared/update_screen.dart';
import 'package:resimilar_challenge/presentation/auth/widgets/otp_code_input.dart';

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
  _HomeRepository({bool hasSuggestion = false})
    : _hasSuggestion = hasSuggestion,
      super(ApiClient(), SessionStore(), _MemoryDatabase());

  final bool _hasSuggestion;

  @override
  Stream<List<ConnectivityResult>> get connectivityChanges => Stream.empty();

  @override
  Future<Map<String, dynamic>> state() async => {
    'state': _hasSuggestion ? 'suggestion' : 'wait_next_round',
    if (!_hasSuggestion) ...{
      'next_round_at': '2026-10-20T08:00:00-03:00',
      'people_nearby': [
        {'radius_km': 30, 'people': 5},
        {'radius_km': 100, 'people': 100},
        {'radius_km': 1000, 'people': 500},
      ],
    },
  };

  @override
  Future<Map<String, dynamic>> suggestion() async => {
    'pair_id': 'pair-1',
    'person': {
      'name': 'Roberto',
      'age': 34,
      'profession': 'Arquiteto',
      'bio': 'Gosto de caminhar, cozinhar e de conversas sem pressa.',
    },
    'photos': const [],
    'has_evaluated_you': true,
    'indicators': {'compatibility': 81, 'similarity': 79},
    'items': [
      {
        'label': 'Como é o seu horário?',
        'their_value': {'display': 'Acordo cedo'},
        'you_accept': {'display': 'Acordo cedo, depende do dia'},
        'diverges': false,
        'dealbreaker': false,
      },
      {
        'label': 'Onde você se vê morando daqui a cinco anos?',
        'their_value': {'display': 'Interior'},
        'you_accept': {'display': 'Interior ou tanto faz'},
        'diverges': false,
        'dealbreaker': true,
      },
      {
        'label': 'Que tipo de viagem você mais gosta de fazer?',
        'their_value': {'display': 'Acampamento'},
        'you_accept': {'display': 'Montanha, praia ou cidade'},
        'diverges': true,
        'dealbreaker': false,
      },
    ],
    'by_category': [
      {'label': 'Rotina', 'similarity': 86, 'compatibility': null},
      {'label': 'Planos', 'similarity': 88, 'compatibility': 73},
    ],
    'distance': {
      'band_km': {'min': 1, 'max': 5},
      'your_radius_km': 30,
      'outside_radius_due_to_flexibility': false,
      'radius_expanded': false,
      'person_can_relocate': false,
    },
  };

  @override
  Future<Map<String, dynamic>> config() async => {
    'min_app_version': '1.0.0',
    'text_scale_limit': 1.3,
    'reasons': {'min_selected': 1},
  };

  @override
  Future<Map<String, dynamic>> requestCode(
    String phone,
    String birthDate,
  ) async => {'code_length': 6, 'resend_after': 60, 'expires_in': 1200};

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
    'categories': [
      {'code': 'habits', 'label': 'Hábitos', 'position': 1},
    ],
    'items': [
      {
        'code': 'exercise',
        'category': 'habits',
        'label': 'Pratica exercício?',
        'position': 1,
        'type': 'single_choice',
        'options': [
          {'code': 'no', 'label': 'Não'},
          {'code': 'sometimes', 'label': 'Às vezes'},
          {'code': 'always', 'label': 'Sempre'},
        ],
        'hideable': true,
      },
    ],
    'report_reasons': [
      {'code': 'fake', 'label': 'Perfil falso'},
      {'code': 'abuse', 'label': 'Fora das regras do aplicativo'},
      {'code': 'offensive', 'label': 'Conteúdo ofensivo'},
    ],
    'decision_reasons': {
      'meet': [
        {'code': 'conversation', 'label': 'Deu vontade de conversar'},
        {'code': 'humor', 'label': 'Parece ter bom humor'},
      ],
      'pass': [
        {'code': 'no_connection', 'label': 'Não senti conexão'},
        {
          'code': 'not_match',
          'label': 'Parece estar num momento diferente do meu',
        },
      ],
    },
  };

  @override
  Future<List<Map<String, dynamic>>> answers() async => [];
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    final figtree = FontLoader('Figtree')
      ..addFont(rootBundle.load('assets/fonts/Figtree-400.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Figtree-600.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Figtree-700.ttf'));
    await figtree.load();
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

    final marker = find.byKey(const ValueKey('bottom-tab-selection'));
    final notch = find.byKey(const ValueKey('bottom-tab-notch-motion'));
    final start = tester.getCenter(marker);
    final notchStart = tester.getCenter(notch);
    final cartasSemantics = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == 'Cartas' &&
          widget.properties.button == true,
    );
    final target = tester.getCenter(cartasSemantics).dx;
    await tester.tap(cartasSemantics);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    final middle = tester.getCenter(marker);
    final notchMiddle = tester.getCenter(notch);
    expect(middle.dx, greaterThan(start.dx));
    expect(middle.dx, lessThan(target));
    expect(notchMiddle.dx, closeTo(middle.dx, 0.1));
    expect(notchMiddle.dx, greaterThan(notchStart.dx));
    final selectedTab = tester.widget<Semantics>(cartasSemantics);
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
    final notch = tester.widget<AnimatedPositionedDirectional>(
      find.byKey(const ValueKey('bottom-tab-notch-motion')),
    );
    final iconTransition = tester.widget<AnimatedSwitcher>(
      find.descendant(
        of: find.byKey(const ValueKey('bottom-tab-selection')),
        matching: find.byType(AnimatedSwitcher),
      ),
    );
    expect(fade.opacity.value, 1);
    expect(notch.duration, Duration.zero);
    expect(notch.width, 56);
    expect(notch.height, 76);
    expect(iconTransition.duration, Duration.zero);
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
          theme: AppTheme.light,
          home: HomeScreen(
            key: ValueKey<String>(viewport.name),
            repository: _HomeRepository(hasSuggestion: true),
            onLoggedOut: () {},
          ),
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

  testWidgets('renders the internal Find tabs and selected label', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomeScreen(
          repository: _HomeRepository(hasSuggestion: true),
          onLoggedOut: () {},
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(
      tester.getSize(find.text('Não é para mim')).height,
      lessThanOrEqualTo(24),
    );
    expect(
      tester.getSize(find.text('Quero Te Conhecer')).height,
      lessThanOrEqualTo(24),
    );
    final passButton = find.ancestor(
      of: find.text('Não é para mim'),
      matching: find.byType(OutlinedButton),
    );
    final meetButton = find.ancestor(
      of: find.text('Quero Te Conhecer'),
      matching: find.byType(FilledButton),
    );
    expect(tester.getSize(passButton).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(meetButton).height, greaterThanOrEqualTo(48));
    expect(
      tester
          .widget<OutlinedButton>(passButton)
          .style
          ?.foregroundColor
          ?.resolve({}),
      AppTheme.light.colorScheme.onSurface,
    );

    expect(find.bySemanticsLabel('Denunciar e bloquear'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Indicadores').first);
    await tester.pumpAndSettle();
    expect(find.text('Indicadores por categoria'), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile('goldens/find_internal_indicators_phone.png'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('captures remaining internal tab states on a phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomeScreen(
          repository: _HomeRepository(hasSuggestion: true),
          onLoggedOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Características').first);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.text('Características e preferências')).height,
      lessThanOrEqualTo(28),
    );
    final acceptanceText = find.text('Fora do que você aceita');
    final acceptedValue = find.text('Interior ou tanto faz');
    expect(
      tester.getTopLeft(acceptanceText).dy,
      greaterThan(tester.getTopLeft(acceptedValue).dy),
    );
    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile('goldens/find_internal_characteristics_phone.png'),
    );
    await tester.drag(
      find.text('Onde você se vê morando daqui a cinco anos?'),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
    final characteristicsScrollPosition = tester
        .getTopLeft(find.text('Que tipo de viagem você mais gosta de fazer?'))
        .dy;
    await tester.tap(find.bySemanticsLabel('Indicadores').first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Características').first);
    await tester.pumpAndSettle();
    expect(
      tester
          .getTopLeft(find.text('Que tipo de viagem você mais gosta de fazer?'))
          .dy,
      closeTo(characteristicsScrollPosition, 1),
      reason: 'alternar subabas deve preservar a posição de rolagem',
    );
    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile(
        'goldens/find_internal_characteristics_scrolled_phone.png',
      ),
    );

    await tester.tap(find.bySemanticsLabel('Denunciar e bloquear'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.text('Perfil falso'));
    await tester.pumpAndSettle();
    final blockCheckbox = tester.widget<CheckboxListTile>(
      find.byType(CheckboxListTile),
    );
    expect(blockCheckbox.value, isTrue);
    expect(
      tester.getSize(find.byType(CheckboxListTile)).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      find.ancestor(
        of: find.text('Denunciar ou bloquear'),
        matching: find.byType(Card),
      ),
      findsNothing,
    );
    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile('goldens/find_internal_report_phone.png'),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.text('Conte o que aconteceu'),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile('goldens/find_internal_report_scrolled_phone.png'),
    );

    await tester.tap(find.bySemanticsLabel('Meu perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Características').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile('goldens/profile_internal_characteristics_phone.png'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('captures characteristics at the reference viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(786, 2426);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomeScreen(
          repository: _HomeRepository(hasSuggestion: true),
          onLoggedOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Características').first);
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile('goldens/find_internal_characteristics_reference.png'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('captures every Find subtab across responsive sizes', (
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
    const tabs = [
      (name: 'general', label: 'Geral'),
      (name: 'indicators', label: 'Indicadores'),
      (name: 'characteristics', label: 'Características'),
      (name: 'report', label: 'Denunciar e bloquear'),
    ];

    for (final viewport in viewports) {
      tester.view.physicalSize = viewport.size;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: HomeScreen(
            key: ValueKey<String>('find-${viewport.name}'),
            repository: _HomeRepository(hasSuggestion: true),
            onLoggedOut: () {},
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      for (final tab in tabs) {
        if (tab.name != 'general') {
          await tester.tap(find.bySemanticsLabel(tab.label).first);
          await tester.pumpAndSettle();
        }
        if (tab.name == 'report') {
          await tester.ensureVisible(find.text('Perfil falso'));
          await tester.tap(find.text('Perfil falso'));
          await tester.pumpAndSettle();
        }
        await expectLater(
          find.byKey(const ValueKey('main-bottom-navigation')),
          matchesGoldenFile('goldens/find_${tab.name}_${viewport.name}.png'),
        );
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('captures complete authentication and update screens', (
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
          theme: AppTheme.light,
          home: AuthScreen(
            repository: _HomeRepository(),
            onAuthenticated: () {},
            onUpdateRequired: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/auth_entry_${viewport.name}.png'),
      );
      await tester.enterText(find.byType(TextField).first, '51987654321');
      await tester.tap(find.byType(TextField).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar o código'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(OtpCodeInput), findsOneWidget);
      await tester.tap(find.byType(TextField).first);
      await tester.enterText(find.byType(TextField).first, '482');
      await tester.pump();
      final confirmButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Confirmar'),
      );
      expect(confirmButton.onPressed, isNotNull);
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/auth_code_${viewport.name}.png'),
      );
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const UpdateScreen()),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/update_${viewport.name}.png'),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
