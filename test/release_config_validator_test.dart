import 'package:flutter_test/flutter_test.dart';

import '../tool/validate_release_config.dart';

void main() {
  test('accepts a complete production configuration', () {
    expect(
      validateReleaseConfig(
        _validConfig(),
        expectedProjectId: 'brewmate-prod',
        iosReversedClientId: 'com.googleusercontent.apps.123-ios',
      ),
      isEmpty,
    );
  });

  test('rejects unsafe flags, mismatched IDs, and placeholders', () {
    final config = _validConfig()
      ..['COFFEE_REQUIRE_FIREBASE'] = false
      ..['COFFEE_DEMO_MODE'] = true
      ..['COFFEE_FIREBASE_API_KEY'] = 'replace-with-api-key'
      ..['COFFEE_FIREBASE_ANDROID_APP_ID'] = '1:999:android:abcdef';

    final errors = validateReleaseConfig(
      config,
      expectedProjectId: 'another-project',
      iosReversedClientId: 'com.googleusercontent.apps.wrong',
    );

    expect(errors, hasLength(6));
    expect(errors, contains('COFFEE_REQUIRE_FIREBASE must be true.'));
    expect(errors, contains('COFFEE_DEMO_MODE must be false.'));
    expect(
      errors,
      contains(
        'COFFEE_FIREBASE_API_KEY must contain a non-placeholder string.',
      ),
    );
    expect(
      errors,
      contains(
        'COFFEE_FIREBASE_PROJECT_ID does not match the deployment project.',
      ),
    );
    expect(
      errors,
      contains(
        'COFFEE_FIREBASE_ANDROID_APP_ID does not match '
        'COFFEE_FIREBASE_MESSAGING_SENDER_ID.',
      ),
    );
    expect(
      errors,
      contains(
        'IOS_GOOGLE_REVERSED_CLIENT_ID does not match '
        'COFFEE_GOOGLE_IOS_CLIENT_ID.',
      ),
    );
  });
}

Map<String, Object?> _validConfig() {
  return {
    'COFFEE_REQUIRE_FIREBASE': true,
    'COFFEE_DEMO_MODE': false,
    'COFFEE_FIREBASE_API_KEY': 'AIzaExample',
    'COFFEE_FIREBASE_PROJECT_ID': 'brewmate-prod',
    'COFFEE_FIREBASE_MESSAGING_SENDER_ID': '123',
    'COFFEE_FIREBASE_AUTH_DOMAIN': 'brewmate-prod.firebaseapp.com',
    'COFFEE_FIREBASE_STORAGE_BUCKET': 'brewmate-prod.firebasestorage.app',
    'COFFEE_FIREBASE_WEB_APP_ID': '1:123:web:abcdef',
    'COFFEE_FIREBASE_ANDROID_APP_ID': '1:123:android:abcdef',
    'COFFEE_FIREBASE_IOS_APP_ID': '1:123:ios:abcdef',
    'COFFEE_IOS_BUNDLE_ID': 'com.developersnoopy.brewmate',
    'COFFEE_FUNCTION_REGION': 'us-central1',
    'COFFEE_GOOGLE_SERVER_CLIENT_ID': '123-server.apps.googleusercontent.com',
    'COFFEE_GOOGLE_IOS_CLIENT_ID': '123-ios.apps.googleusercontent.com',
  };
}
