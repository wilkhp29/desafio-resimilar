import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/design/app_tokens.g.dart';
import 'core/network/api_client.dart';
import 'core/session/session_store.dart';
import 'data/local/local_database.dart';
import 'data/repositories/resimilar_repository.dart';
import 'presentation/auth/auth_screen.dart';
import 'presentation/home/home_screen.dart';
import 'presentation/shared/update_screen.dart';

class ResimilarApp extends StatefulWidget {
  const ResimilarApp({super.key});

  @override
  State<ResimilarApp> createState() => _ResimilarAppState();
}

class _ResimilarAppState extends State<ResimilarApp>
    with WidgetsBindingObserver {
  late final ResimilarRepository repository = ResimilarRepository(
    ApiClient(),
    SessionStore(),
    LocalDatabase(),
  );
  bool? _authenticated;
  bool _updateRequired = false;
  double _textScaleLimit = 1.3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _updateRequired) _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final config = await repository.config();
      _textScaleLimit = (config['text_scale_limit'] as num?)?.toDouble() ?? 1.3;
      if (_versionLess(
        ApiClient.appVersion,
        config['min_app_version']?.toString() ?? '1.0.0',
      )) {
        setState(() {
          _updateRequired = true;
          _authenticated = false;
        });
        return;
      }
      if (_updateRequired && mounted) setState(() => _updateRequired = false);
    } on ApiFailure catch (error) {
      if (error.updateRequired) {
        setState(() {
          _updateRequired = true;
          _authenticated = false;
        });
        return;
      }
    }
    final authenticated = await repository.restore();
    if (mounted) setState(() => _authenticated = authenticated);
  }

  bool _versionLess(String current, String minimum) {
    final a = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final b = minimum.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x < y;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      // The kit places the gray app chassis on a white page. Keeping the
      // scaffold white preserves the visible rounded frame around each area.
      scaffoldBackgroundColor: AppColors.colorSurfaceRaised,
      colorScheme: const ColorScheme.light(
        primary: AppColors.colorBrandDefault,
        onPrimary: AppColors.colorContentOnBrand,
        secondary: AppColors.colorContentDefault,
        surface: AppColors.colorSurfaceRaised,
        onSurface: AppColors.colorContentDefault,
        error: AppColors.colorErrorDefault,
        onError: AppColors.colorContentInverse,
      ),
      textTheme: TextTheme(
        headlineLarge: AppType.styles['text-title-lg'],
        headlineMedium: AppType.styles['text-title-md'],
        titleLarge: AppType.styles['text-title-md'],
        titleMedium: AppType.styles['text-title-sm'],
        bodyLarge: AppType.styles['text-body'],
        bodyMedium: AppType.styles['text-body-sm'],
        bodySmall: AppType.styles['text-caption'],
        labelLarge: AppType.styles['text-body-strong'],
        labelMedium: AppType.styles['text-label'],
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.radiusControl),
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.radiusControl),
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.radiusControl),
            ),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.colorSurfaceRaised,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.colorBorderSubtle),
          borderRadius: BorderRadius.circular(AppRadius.radiusCard),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.spaceMd,
          vertical: AppSpace.spaceSm,
        ),
        filled: true,
        fillColor: AppColors.colorSurfaceField,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.radiusControl),
          borderSide: const BorderSide(
            color: AppColors.colorBorderField,
            width: AppBorder.borderHairline,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.radiusControl),
          borderSide: const BorderSide(
            color: AppColors.colorBorderField,
            width: AppBorder.borderHairline,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.radiusControl),
          borderSide: BorderSide(
            color: AppColors.colorBorderStrong,
            width: AppBorder.borderEmphasis,
          ),
        ),
      ),
    );
    return MaterialApp(
      title: 'Resimilar',
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(maxScaleFactor: _textScaleLimit),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      theme: theme,
      home: _authenticated == null
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _updateRequired
          ? const UpdateScreen()
          : _authenticated!
          ? HomeScreen(
              repository: repository,
              onLoggedOut: () => setState(() => _authenticated = false),
            )
          : AuthScreen(
              repository: repository,
              onAuthenticated: () => setState(() => _authenticated = true),
              onUpdateRequired: () => setState(() => _updateRequired = true),
            ),
    );
  }
}
