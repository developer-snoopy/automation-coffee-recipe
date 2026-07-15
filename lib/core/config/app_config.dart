import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class AppConfig {
  const AppConfig({
    required this.demoMode,
    required this.requireFirebase,
    required this.firebaseOptions,
    required this.googleClientId,
    required this.googleServerClientId,
    required this.functionRegion,
  });

  factory AppConfig.fromEnvironment() {
    const demoMode = bool.fromEnvironment('COFFEE_DEMO_MODE');
    const requireFirebase = bool.fromEnvironment('COFFEE_REQUIRE_FIREBASE');

    const apiKey = String.fromEnvironment('COFFEE_FIREBASE_API_KEY');
    const projectId = String.fromEnvironment('COFFEE_FIREBASE_PROJECT_ID');
    const senderId = String.fromEnvironment(
      'COFFEE_FIREBASE_MESSAGING_SENDER_ID',
    );
    const authDomain = String.fromEnvironment('COFFEE_FIREBASE_AUTH_DOMAIN');
    const storageBucket = String.fromEnvironment(
      'COFFEE_FIREBASE_STORAGE_BUCKET',
    );
    const googleIosClientId = String.fromEnvironment(
      'COFFEE_GOOGLE_IOS_CLIENT_ID',
    );
    const googleServerClientId = String.fromEnvironment(
      'COFFEE_GOOGLE_SERVER_CLIENT_ID',
    );
    const functionRegion = String.fromEnvironment(
      'COFFEE_FUNCTION_REGION',
      defaultValue: 'us-central1',
    );

    final appId = kIsWeb
        ? const String.fromEnvironment('COFFEE_FIREBASE_WEB_APP_ID')
        : switch (defaultTargetPlatform) {
            TargetPlatform.android => const String.fromEnvironment(
              'COFFEE_FIREBASE_ANDROID_APP_ID',
            ),
            TargetPlatform.iOS || TargetPlatform.macOS =>
              const String.fromEnvironment('COFFEE_FIREBASE_IOS_APP_ID'),
            _ => const String.fromEnvironment('COFFEE_FIREBASE_WEB_APP_ID'),
          };

    final configured =
        apiKey.isNotEmpty &&
        projectId.isNotEmpty &&
        senderId.isNotEmpty &&
        appId.isNotEmpty;

    return AppConfig(
      demoMode: demoMode || !configured,
      requireFirebase: requireFirebase,
      googleClientId: googleIosClientId.isEmpty ? null : googleIosClientId,
      googleServerClientId: googleServerClientId.isEmpty
          ? null
          : googleServerClientId,
      functionRegion: functionRegion,
      firebaseOptions: configured
          ? FirebaseOptions(
              apiKey: apiKey,
              appId: appId,
              messagingSenderId: senderId,
              projectId: projectId,
              authDomain: authDomain.isEmpty ? null : authDomain,
              storageBucket: storageBucket.isEmpty ? null : storageBucket,
              iosBundleId:
                  !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
                  ? const String.fromEnvironment(
                      'COFFEE_IOS_BUNDLE_ID',
                      defaultValue: 'com.developersnoopy.brewmate',
                    )
                  : null,
            )
          : null,
    );
  }

  final bool demoMode;
  final bool requireFirebase;
  final FirebaseOptions? firebaseOptions;
  final String? googleClientId;
  final String? googleServerClientId;
  final String functionRegion;

  bool get isValid => !requireFirebase || firebaseOptions != null;
}
