import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:resimilar_challenge/core/design/app_tokens.g.dart';
import 'package:resimilar_challenge/core/design/app_theme.dart';
import 'package:resimilar_challenge/core/network/api_client.dart';
import 'package:resimilar_challenge/core/session/session_store.dart';
import 'package:resimilar_challenge/data/local/local_database.dart';
import 'package:resimilar_challenge/data/repositories/resimilar_repository.dart';
import 'package:resimilar_challenge/presentation/home/home_screen.dart';
import 'package:resimilar_challenge/presentation/auth/auth_screen.dart';
import 'package:resimilar_challenge/presentation/shared/update_screen.dart';
import 'package:resimilar_challenge/presentation/shared/widgets.dart';
import 'package:resimilar_challenge/presentation/auth/widgets/otp_code_input.dart';

class _MemoryDatabase extends LocalDatabase {
  final List<Map<String, dynamic>> writtenAnswers = [];

  @override
  Future<void> saveAnswers(List<dynamic> answers) async {
    writtenAnswers
      ..clear()
      ..addAll(answers.cast<Map<String, dynamic>>());
  }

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
  _HomeRepository({
    bool hasSuggestion = false,
    bool hasPhotos = false,
    this.pendingStep,
    this.pendingDecision = 'pass',
  }) : _hasSuggestion = hasSuggestion,
       _hasPhotos = hasPhotos,
       super(ApiClient(), SessionStore(), _MemoryDatabase());

  final String? pendingStep;
  final String pendingDecision;
  final bool _hasSuggestion;
  final bool _hasPhotos;
  final List<Map<String, dynamic>> queuedWrites = [];

  @override
  Future<void> queueAnswer(String code, Map<String, dynamic> fields) async {
    queuedWrites.add({'code': code, ...fields});
  }

  @override
  Stream<List<ConnectivityResult>> get connectivityChanges => Stream.empty();

  @override
  Future<Map<String, dynamic>> state() async => pendingStep != null
      ? {
          'state': 'pending_step',
          'pending': {
            'pair_id': 'pair-1',
            'decision': pendingDecision,
            'step': pendingStep,
            'person': {'name': 'Roberto'},
          },
        }
      : {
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
    'photos': _hasPhotos
        ? [
            {
              'id': 'photo-1',
              'url': 'https://example.invalid/1.jpg',
              'caption': 'Foto 1',
            },
            {
              'id': 'photo-2',
              'url': 'https://example.invalid/2.jpg',
              'caption': 'Foto 2',
            },
            {
              'id': 'photo-3',
              'url': 'https://example.invalid/3.jpg',
              'caption': 'Foto 3',
            },
          ]
        : const [],
    'has_evaluated_you': true,
    'indicators': {'compatibility': 81, 'similarity': 79},
    'items': [
      {
        'label': 'Procurando por',
        'their_value': {'display': 'Relacionamento sério'},
        'you_accept': {'display': 'Relacionamento sério ou algo leve'},
        'diverges': false,
        'dealbreaker': false,
      },
      {
        'label': 'Fuma?',
        'their_value': {'display': 'Sim'},
        'you_accept': {'display': 'Não'},
        'diverges': true,
        'dealbreaker': true,
      },
      {
        'label': 'Tem filhos?',
        'their_value': {'display': 'Não'},
        'you_accept': {'display': 'Sim ou não'},
        'diverges': false,
        'dealbreaker': false,
      },
      {
        'label': 'Quantos filhos quer ter?',
        'their_value': {'display': '2'},
        'you_accept': {'display': '0, 1 ou 2'},
        'diverges': false,
        'dealbreaker': false,
      },
      {
        'label': 'Altura',
        'their_value': {'display': '1,78 m'},
        'you_accept': {'display': 'Acima de 1,70 m'},
        'diverges': false,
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
        'code': 'searching',
        'category': 'habits',
        'label': 'Procurando por',
        'position': 1,
        'type': 'multiple_choice',
        'options': [
          {'code': 'serious', 'label': 'Relacionamento sério'},
          {'code': 'light', 'label': 'Algo leve'},
          {'code': 'unsure', 'label': 'Ainda não sei'},
        ],
        'hideable': true,
      },
      {
        'code': 'exercise',
        'category': 'habits',
        'label': 'Pratica exercício?',
        'position': 2,
        'type': 'single_choice',
        'options': [
          {'code': 'no', 'label': 'Não'},
          {'code': 'sometimes', 'label': 'Às vezes'},
          {'code': 'always', 'label': 'Sempre'},
        ],
        'hideable': true,
      },
      {
        'code': 'children',
        'category': 'habits',
        'label': 'Tem filhos?',
        'position': 3,
        'type': 'single_choice',
        'options': [
          {'code': 'no', 'label': 'Não'},
          {'code': 'yes', 'label': 'Sim'},
        ],
        'hideable': true,
      },
      {
        'code': 'height',
        'category': 'habits',
        'label': 'Altura',
        'position': 4,
        'type': 'numeric',
        'min': 1.4,
        'max': 2.1,
        'step': 0.01,
        'unit': 'm',
        'hideable': true,
      },
    ],
    'report_reasons': [
      {'code': 'fake', 'label': 'Perfil falso'},
      {'code': 'abuse', 'label': 'Fora das regras do aplicativo'},
      {'code': 'offensive', 'label': 'Conteúdo ofensivo'},
    ],
    'suggestion_reasons': [
      {'code': 'missing', 'label': 'Senti falta de alguma preferência'},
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
  Future<List<Map<String, dynamic>>> answers() async => [
    {
      'code': 'searching',
      'self': ['serious'],
      'accepted': ['serious', 'light'],
      'dealbreaker': false,
      'hidden': false,
    },
    {
      'code': 'exercise',
      'self': ['no'],
      'accepted': ['no', 'sometimes', 'always'],
      'dealbreaker': false,
      'hidden': false,
    },
    {
      'code': 'children',
      'self': ['no'],
      'accepted': ['no'],
      'dealbreaker': true,
      'hidden': false,
    },
    {
      'code': 'height',
      'self': 1.65,
      'accepted': {'min': 1.55, 'max': 1.80},
      'dealbreaker': false,
      'hidden': false,
    },
  ];
}

void main() {
  testWidgets('PillTabs maps visual icon slots to logical destinations', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var selectedIndex = 0;
    final changes = <int>[];
    const icons = [
      PhosphorIconsRegular.identificationCard,
      PhosphorIconsRegular.chartBar,
      PhosphorIconsRegular.slidersHorizontal,
      PhosphorIconsRegular.article,
      PhosphorIconsRegular.listChecks,
      PhosphorIconsRegular.penNib,
      PhosphorIconsRegular.gift,
      PhosphorIconsRegular.prohibit,
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => PillTabs(
              key: const ValueKey('find-top-tabs'),
              labels: const [
                'Geral',
                'Indicadores',
                'Características',
                'Denunciar e bloquear',
              ],
              icons: icons,
              visualTabIndices: const [0, 1, 2, 7],
              index: selectedIndex,
              onChanged: (index) {
                changes.add(index);
                setState(() => selectedIndex = index);
              },
            ),
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('top-tab-selection-shape')),
      findsOneWidget,
    );
    for (var slot = 0; slot < icons.length; slot++) {
      expect(find.byKey(ValueKey('top-tab-icon-$slot')), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('find-top-tabs')),
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.button == true,
        ),
      ),
      findsNWidgets(4),
    );
    for (final label in [
      'Geral',
      'Indicadores',
      'Características',
      'Denunciar e bloquear',
    ]) {
      final targetSemantics = find.descendant(
        of: find.byKey(const ValueKey('find-top-tabs')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.button == true &&
              widget.properties.label == label,
        ),
      );
      final target = tester.getRect(targetSemantics);
      expect(target.width, greaterThanOrEqualTo(48));
      expect(target.height, greaterThanOrEqualTo(48));
    }

    await tester.tap(
      find.byKey(const ValueKey('top-tab-icon-4')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(changes, isEmpty);

    await tester.tap(find.byKey(const ValueKey('top-tab-icon-7')));
    await tester.pumpAndSettle();
    expect(changes, [3]);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Denunciar e bloquear' &&
            widget.properties.selected == true,
      ),
      findsOneWidget,
    );
  });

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

  testWidgets(
    'matches the compact home navigation positions in the reference',
    (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(786, 2114);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: HomeScreen(repository: _HomeRepository(), onLoggedOut: () {}),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      final marker = find.byKey(const ValueKey('bottom-tab-selection'));
      final notch = find.byKey(const ValueKey('bottom-tab-notch-motion'));
      expect(tester.getCenter(marker).dx, closeTo(42, 1));
      expect(tester.getRect(marker).width, closeTo(40, 1));
      expect(tester.getRect(notch).width, closeTo(58, 1));

      const expectedCenters = <String, double>{
        'Cartas': 94.5,
        'Conexões': 133,
        'Meu perfil': 171.5,
        'Conversas': 210,
        'Interesses': 248.5,
        'Mais': 287,
      };
      for (final entry in expectedCenters.entries) {
        final target = find.bySemanticsLabel(entry.key);
        expect(tester.getCenter(target).dx, closeTo(entry.value, 1));
        expect(tester.getRect(target).width, greaterThanOrEqualTo(48));
        expect(tester.getRect(target).height, greaterThanOrEqualTo(48));
      }

      final profileIcon = tester.widget<PhosphorIcon>(
        find.descendant(
          of: find.bySemanticsLabel('Meu perfil'),
          matching: find.byType(PhosphorIcon),
        ),
      );
      final profileIconBackground = tester.widget<Container>(
        find.byKey(const ValueKey('bottom-tab-icon-background-3')),
      );
      expect(profileIcon.color, AppColors.colorContentInverse);
      expect(
        (profileIconBackground.decoration! as BoxDecoration).color,
        AppColors.colorSurfaceMedia,
      );
    },
  );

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
    expect(notch.width, 58);
    expect(notch.height, 60.5);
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

  testWidgets(
    'Find preserves eight visual icons with four interactive destinations',
    (tester) async {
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

      Finder selected(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == label &&
            widget.properties.selected == true,
      );

      expect(find.byKey(const ValueKey('top-tab-label-rail')), findsOneWidget);
      for (var slot = 0; slot < 8; slot++) {
        expect(find.byKey(ValueKey('top-tab-icon-$slot')), findsOneWidget);
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('find-top-tabs')),
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.button == true,
          ),
        ),
        findsNWidgets(4),
      );

      for (final slot in [3, 4, 5, 6]) {
        await tester.tapAt(
          tester.getCenter(find.byKey(ValueKey('top-tab-icon-$slot'))),
        );
        await tester.pumpAndSettle();
        expect(selected('Geral'), findsOneWidget);
      }

      await tester.tap(find.bySemanticsLabel('Indicadores'));
      await tester.pumpAndSettle();
      expect(selected('Indicadores'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Denunciar e bloquear'));
      await tester.pumpAndSettle();
      expect(selected('Denunciar e bloquear'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Características'));
      await tester.pumpAndSettle();
      expect(selected('Características'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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
    final acceptedValue = find.text('Não').first;
    expect(
      tester.getTopLeft(acceptanceText).dy,
      greaterThan(tester.getTopLeft(acceptedValue).dy),
    );
    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile('goldens/find_internal_characteristics_phone.png'),
    );
    await tester.drag(find.text('Fuma?'), const Offset(0, -420));
    await tester.pumpAndSettle();
    final characteristicsScrollPosition = tester
        .getTopLeft(find.text('Altura'))
        .dy;
    await tester.tap(find.bySemanticsLabel('Indicadores').first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Características').first);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Altura')).dy,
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

  testWidgets('captures profile characteristics at the reference viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(786, 3246);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final repository = _HomeRepository(hasSuggestion: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomeScreen(repository: repository, onLoggedOut: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Meu perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Características').first);
    await tester.pumpAndSettle();

    expect(find.text('Sem restrições'), findsOneWidget);
    expect(find.text('Às vezes'), findsOneWidget);
    expect(find.text('__all__'), findsNothing);

    await expectLater(
      find.byKey(const ValueKey('main-bottom-navigation')),
      matchesGoldenFile(
        'goldens/profile_internal_characteristics_reference.png',
      ),
    );

    await tester.tap(find.text('Sem restrições'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('accepted-exercise-no')));
    await tester.pump();
    expect(repository.queuedWrites.single, {
      'code': 'exercise',
      'accepted': ['sometimes', 'always'],
    });
    expect(repository.queuedWrites.single.values, isNot(contains('__all__')));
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

  testWidgets('captures post-decision Find states across responsive sizes', (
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
    final states = [
      (name: 'step2', step: 'step2', decision: 'meet'),
      (name: 'meet_reasons', step: 'reasons', decision: 'meet'),
      (name: 'pass_reasons', step: 'reasons', decision: 'pass'),
    ];

    for (final viewport in viewports) {
      tester.view.physicalSize = viewport.size;
      for (final state in states) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: HomeScreen(
              key: ValueKey<String>('pending-${state.name}-${viewport.name}'),
              repository: _HomeRepository(
                pendingStep: state.step,
                pendingDecision: state.decision,
              ),
              onLoggedOut: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('top-tab-label-rail')), findsNothing);
        expect(
          find.byKey(const ValueKey('main-bottom-navigation')),
          findsOneWidget,
        );
        await expectLater(
          find.byKey(const ValueKey('main-bottom-navigation')),
          matchesGoldenFile('goldens/find_${state.name}_${viewport.name}.png'),
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('matches the Find header and General profile composition', (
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

    expect(find.byKey(const ValueKey('top-tab-label-rail')), findsOneWidget);
    for (final label in [
      'Geral',
      'Indicadores',
      'Características',
      'Denunciar e bloquear',
    ]) {
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == label &&
              widget.properties.button == true,
        ),
        findsOneWidget,
      );
    }
    expect(
      find
          .descendant(
            of: find.byKey(const ValueKey('find-top-tabs')),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics && widget.properties.button == true,
            ),
          )
          .evaluate(),
      hasLength(4),
    );
    expect(find.text('Geral'), findsOneWidget);

    final bio = find.text(
      'Gosto de caminhar, cozinhar e de conversas sem pressa.',
    );
    final profession = find.text('Arquiteto');
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    final indicators = find.text('Indicadores').last;
    expect(
      tester.getTopLeft(bio).dy,
      lessThan(tester.getTopLeft(profession).dy),
    );
    expect(
      tester.getTopLeft(profession).dy,
      lessThan(tester.getTopLeft(indicators).dy),
    );
    expect(find.byKey(const ValueKey('find-indicator-card-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('find-indicator-card-1')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('find-indicator-card-0')),
        matching: find.text('81%'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('find-indicator-card-1')),
        matching: find.text('79%'),
      ),
      findsOneWidget,
    );
    expect(find.text('Não é para mim'), findsOneWidget);
    expect(find.text('Quero Te Conhecer'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Distância'), findsOneWidget);
    expect(find.text('1–5 km de você'), findsOneWidget);
    expect(find.text('Não é para mim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows photo pagination only for the available photos', (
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
          repository: _HomeRepository(hasSuggestion: true, hasPhotos: true),
          onLoggedOut: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('find-photo-dot-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('find-photo-dot-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('find-photo-dot-2')), findsOneWidget);
    expect(find.text('1/3'), findsNothing);
    expect(
      tester
          .widget<Text>(
            find.text('Gosto de caminhar, cozinhar e de conversas sem pressa.'),
          )
          .style,
      AppType.styles['text-caption']?.copyWith(fontSize: 11.5),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps decision labels inside the buttons on a narrow phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomeScreen(
          repository: _HomeRepository(hasSuggestion: true, hasPhotos: true),
          onLoggedOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Não é para mim', 'Quero Te Conhecer']) {
      expect(find.text(label), findsOneWidget);
      expect(
        find.ancestor(of: find.text(label), matching: find.byType(FittedBox)),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('preserves decision label padding at 1.3 text scale', (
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
          theme: AppTheme.light,
          home: HomeScreen(
            repository: _HomeRepository(hasSuggestion: true, hasPhotos: true),
            onLoggedOut: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Não é para mim', 'Quero Te Conhecer']) {
      final labelText = tester.widget<Text>(find.text(label));
      expect(labelText.maxLines, 2);
      expect(
        find.ancestor(of: find.text(label), matching: find.byType(FittedBox)),
        findsNothing,
      );
    }
    expect(tester.takeException(), isNull);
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
