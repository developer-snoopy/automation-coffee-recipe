import 'dart:convert';
import 'dart:io';

const _expectedBundleId = 'com.developersnoopy.brewmate';
const _googleClientSuffix = '.apps.googleusercontent.com';
const _requiredStringKeys = <String>[
  'COFFEE_FIREBASE_API_KEY',
  'COFFEE_FIREBASE_PROJECT_ID',
  'COFFEE_FIREBASE_MESSAGING_SENDER_ID',
  'COFFEE_FIREBASE_AUTH_DOMAIN',
  'COFFEE_FIREBASE_STORAGE_BUCKET',
  'COFFEE_FIREBASE_WEB_APP_ID',
  'COFFEE_FIREBASE_ANDROID_APP_ID',
  'COFFEE_FIREBASE_IOS_APP_ID',
  'COFFEE_IOS_BUNDLE_ID',
  'COFFEE_FUNCTION_REGION',
  'COFFEE_GOOGLE_SERVER_CLIENT_ID',
  'COFFEE_GOOGLE_IOS_CLIENT_ID',
];

void main(List<String> arguments) {
  String? configPath;
  String? expectedProjectId;
  String? iosReversedClientId;

  for (var index = 0; index < arguments.length; index++) {
    final argument = arguments[index];
    switch (argument) {
      case '--project-id':
        expectedProjectId = _optionValue(arguments, ++index, argument);
      case '--ios-reversed-client-id':
        iosReversedClientId = _optionValue(arguments, ++index, argument);
      default:
        if (argument.startsWith('-') || configPath != null) {
          _usageError('Unknown or duplicate argument: $argument');
        }
        configPath = argument;
    }
  }

  if (configPath == null) {
    _usageError('A Firebase configuration JSON path is required.');
  }

  final file = File(configPath);
  if (!file.existsSync()) {
    stderr.writeln('Release configuration file does not exist.');
    exitCode = 1;
    return;
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(file.readAsStringSync());
  } on FormatException {
    stderr.writeln('Release configuration is not valid JSON.');
    exitCode = 1;
    return;
  }

  if (decoded is! Map<String, Object?>) {
    stderr.writeln('Release configuration must be a JSON object.');
    exitCode = 1;
    return;
  }

  final errors = validateReleaseConfig(
    decoded,
    expectedProjectId: expectedProjectId,
    iosReversedClientId: iosReversedClientId,
  );
  if (errors.isNotEmpty) {
    stderr.writeln('Release Firebase configuration is invalid:');
    for (final error in errors) {
      stderr.writeln('- $error');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln('Release Firebase configuration is valid.');
}

List<String> validateReleaseConfig(
  Map<String, Object?> config, {
  String? expectedProjectId,
  String? iosReversedClientId,
}) {
  final errors = <String>[];
  final values = <String, String>{};

  if (config['COFFEE_REQUIRE_FIREBASE'] != true) {
    errors.add('COFFEE_REQUIRE_FIREBASE must be true.');
  }
  if (config['COFFEE_DEMO_MODE'] != false) {
    errors.add('COFFEE_DEMO_MODE must be false.');
  }

  for (final key in _requiredStringKeys) {
    final rawValue = config[key];
    if (rawValue is! String ||
        rawValue.trim().isEmpty ||
        _looksLikePlaceholder(rawValue)) {
      errors.add('$key must contain a non-placeholder string.');
      continue;
    }
    values[key] = rawValue.trim();
  }

  final projectId = values['COFFEE_FIREBASE_PROJECT_ID'];
  if (expectedProjectId != null &&
      projectId != null &&
      projectId != expectedProjectId.trim()) {
    errors.add(
      'COFFEE_FIREBASE_PROJECT_ID does not match the deployment project.',
    );
  }

  final senderId = values['COFFEE_FIREBASE_MESSAGING_SENDER_ID'];
  if (senderId != null && !RegExp(r'^\d+$').hasMatch(senderId)) {
    errors.add('COFFEE_FIREBASE_MESSAGING_SENDER_ID must contain only digits.');
  }

  _validateAppId(
    values,
    errors,
    key: 'COFFEE_FIREBASE_WEB_APP_ID',
    platform: 'web',
    senderId: senderId,
  );
  _validateAppId(
    values,
    errors,
    key: 'COFFEE_FIREBASE_ANDROID_APP_ID',
    platform: 'android',
    senderId: senderId,
  );
  _validateAppId(
    values,
    errors,
    key: 'COFFEE_FIREBASE_IOS_APP_ID',
    platform: 'ios',
    senderId: senderId,
  );

  final bundleId = values['COFFEE_IOS_BUNDLE_ID'];
  if (bundleId != null && bundleId != _expectedBundleId) {
    errors.add('COFFEE_IOS_BUNDLE_ID must be $_expectedBundleId.');
  }

  final functionRegion = values['COFFEE_FUNCTION_REGION'];
  if (functionRegion != null &&
      !RegExp(r'^[a-z]+-[a-z0-9]+[0-9]$').hasMatch(functionRegion)) {
    errors.add('COFFEE_FUNCTION_REGION is not a valid region name.');
  }

  for (final key in [
    'COFFEE_GOOGLE_SERVER_CLIENT_ID',
    'COFFEE_GOOGLE_IOS_CLIENT_ID',
  ]) {
    final clientId = values[key];
    if (clientId != null &&
        !RegExp(
          r'^[A-Za-z0-9-]+\.apps\.googleusercontent\.com$',
        ).hasMatch(clientId)) {
      errors.add('$key is not a valid Google OAuth client ID.');
    }
  }

  final iosClientId = values['COFFEE_GOOGLE_IOS_CLIENT_ID'];
  if (iosReversedClientId != null && iosClientId != null) {
    final clientPrefix = iosClientId.endsWith(_googleClientSuffix)
        ? iosClientId.substring(
            0,
            iosClientId.length - _googleClientSuffix.length,
          )
        : '';
    final expectedReversedClientId = 'com.googleusercontent.apps.$clientPrefix';
    if (clientPrefix.isNotEmpty &&
        iosReversedClientId.trim() != expectedReversedClientId) {
      errors.add(
        'IOS_GOOGLE_REVERSED_CLIENT_ID does not match '
        'COFFEE_GOOGLE_IOS_CLIENT_ID.',
      );
    }
  }

  return errors;
}

void _validateAppId(
  Map<String, String> values,
  List<String> errors, {
  required String key,
  required String platform,
  required String? senderId,
}) {
  final value = values[key];
  if (value == null) return;

  final match = RegExp(
    '^1:(\\d+):$platform:[A-Za-z0-9]+'
    r'$',
  ).firstMatch(value);
  if (match == null) {
    errors.add('$key is not a valid Firebase $platform app ID.');
    return;
  }
  if (senderId != null && match.group(1) != senderId) {
    errors.add('$key does not match COFFEE_FIREBASE_MESSAGING_SENDER_ID.');
  }
}

bool _looksLikePlaceholder(String value) {
  final normalized = value.trim().toLowerCase();
  return normalized.contains('replace-with') ||
      normalized.contains('your_') ||
      normalized.contains('your-') ||
      normalized.contains('<') ||
      normalized.contains('>');
}

String _optionValue(List<String> arguments, int index, String option) {
  if (index >= arguments.length || arguments[index].startsWith('-')) {
    _usageError('$option requires a value.');
  }
  return arguments[index];
}

Never _usageError(String message) {
  stderr
    ..writeln(message)
    ..writeln(
      'Usage: dart run tool/validate_release_config.dart <config.json> '
      '[--project-id <id>] '
      '[--ios-reversed-client-id <id>]',
    );
  exit(64);
}
