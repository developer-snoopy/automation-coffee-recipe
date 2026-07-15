import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/web/url_strategy.dart';
import 'core/widgets/app_scope.dart';
import 'data/firebase_coffee_backend.dart';
import 'data/local_coffee_backend.dart';
import 'domain/coffee_backend.dart';
import 'routing/app_router.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  configureUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final config = AppConfig.fromEnvironment();
    if (!config.isValid) {
      runApp(
        const BootstrapFailureApp(
          message: 'Firebase 설정이 필요합니다. README의 운영 모드 설정을 확인하세요.',
        ),
      );
      return;
    }

    final CoffeeBackend backend;
    if (config.demoMode) {
      backend = LocalCoffeeBackend(await SharedPreferences.getInstance());
    } else {
      await Firebase.initializeApp(options: config.firebaseOptions);
      backend = FirebaseCoffeeBackend(
        googleClientId: config.googleClientId,
        googleServerClientId: config.googleServerClientId,
        functionRegion: config.functionRegion,
      );
    }

    final controller = AppController(backend: backend);
    await controller.initialize();
    runApp(BrewMateApp(controller: controller));
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'BrewMate bootstrap',
      ),
    );
    runApp(BootstrapFailureApp(message: error.toString()));
  }
}

class BrewMateApp extends StatefulWidget {
  const BrewMateApp({
    required this.controller,
    this.disposeController = true,
    super.key,
  });

  final AppController controller;
  final bool disposeController;

  @override
  State<BrewMateApp> createState() => _BrewMateAppState();
}

class _BrewMateAppState extends State<BrewMateApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final GoRouter _router;
  StreamSubscription<String>? _notificationSubscription;
  String? _shownError;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(widget.controller);
    widget.controller.addListener(_handleControllerChange);
    _notificationSubscription = widget.controller.notificationRoutes.listen(
      _router.go,
    );
  }

  void _handleControllerChange() {
    final message = widget.controller.errorMessage;
    if (message == null || message == _shownError) return;
    _shownError = message;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
      widget.controller.clearError();
      _shownError = null;
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChange);
    unawaited(_notificationSubscription?.cancel());
    _router.dispose();
    if (widget.disposeController) widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: widget.controller,
      child: MaterialApp.router(
        scaffoldMessengerKey: _messengerKey,
        title: 'BrewMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}

class BootstrapFailureApp extends StatelessWidget {
  const BootstrapFailureApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BrewMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 52),
                      const SizedBox(height: 20),
                      Text(
                        '앱을 시작하지 못했습니다',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      Text(message, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
