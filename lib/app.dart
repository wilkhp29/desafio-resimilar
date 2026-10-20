import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/design/app_theme.dart';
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
    final theme = AppTheme.light;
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
