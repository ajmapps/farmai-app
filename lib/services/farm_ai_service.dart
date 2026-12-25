import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class FarmAIException implements Exception {
  final String message;
  const FarmAIException(this.message);

  @override
  String toString() => message;
}

class FarmAIService {
  static const String _appId = String.fromEnvironment('BACK4APP_APP_ID');
  static const String _clientKey = String.fromEnvironment('BACK4APP_CLIENT_KEY');
  static const String _rawServerUrl = String.fromEnvironment(
    'BACK4APP_SERVER_URL',
    defaultValue: 'https://parseapi.back4app.com',
  );

  static String get _serverUrl {
    final trimmed = _rawServerUrl.trim().isEmpty
        ? 'https://parseapi.back4app.com'
        : _rawServerUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static bool get isConfigured => _appId.isNotEmpty && _clientKey.isNotEmpty;

  /// Calls Back4App Cloud Code "askFarmAI" (supports text + optional animal photo).
  static Future<String> askFarmAI({
    required String prompt,
    required String animalKey,
    required String languageName,
    required String languageCode,
    String? imageBase64,
  }) async {
    if (!isConfigured) {
      throw const FarmAIException(
        'Back4App secrets missing. Add BACK4APP_APP_ID and BACK4APP_CLIENT_KEY in GitHub Actions Secrets.',
      );
    }

    final uri = Uri.parse('$_serverUrl/functions/askFarmAI');
    final hasImage = imageBase64 != null && imageBase64.isNotEmpty;

    final body = <String, dynamic>{
      'prompt': prompt,
      'message': prompt,
      'question': prompt,
      'animal': animalKey,
      'language': languageName,
      'languageCode': languageCode,
      'halalOnly': true,
    };
    if (hasImage) {
      body['imageBase64'] = imageBase64;
    }

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'X-Parse-Application-Id': _appId,
              'X-Parse-Client-Key': _clientKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(Duration(seconds: hasImage ? 45 : 30));

      final decoded = _tryDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final result = decoded?['result'];
        if (result is String && result.trim().isNotEmpty) {
          return result.trim();
        }
        if (result is Map) {
          final candidate = result['answer'] ??
              result['reply'] ??
              result['response'] ??
              result['message'] ??
              result['text'];
          if (candidate != null && candidate.toString().trim().isNotEmpty) {
            return candidate.toString().trim();
          }
          return const JsonEncoder.withIndent('  ').convert(result);
        }
        throw const FarmAIException(
          'Empty response received from FarmAI cloud service.',
        );
      }

      final errorMsg = decoded?['error']?.toString() ??
          'Server error (${response.statusCode}).';
      throw FarmAIException(errorMsg);
    } on TimeoutException {
      throw const FarmAIException(
        'Request timed out. Please check your internet and try again.',
      );
    } on FarmAIException {
      rethrow;
    } catch (e) {
      throw FarmAIException('Network error: $e');
    }
  }

  static Map<String, dynamic>? _tryDecode(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map<String, dynamic>) return data;
    } catch (_) {}
    return null;
  }
}
