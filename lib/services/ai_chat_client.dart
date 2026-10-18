import 'dart:convert';

import 'package:http/http.dart' as http;

/// Cliente mínimo para endpoints de chat compatíveis com a API da OpenAI.
///
/// A credencial não fica no código-fonte. Configure em build/run com:
/// `--dart-define=AI_API_TOKEN=...`.
class AiChatClient {
  static const String _defaultBaseUrl = String.fromEnvironment(
    'AI_API_BASE_URL',
    defaultValue: 'https://9router.nozdog.xyz/v1',
  );
  static const String _defaultToken = String.fromEnvironment('AI_API_TOKEN');
  static const String _defaultModel = String.fromEnvironment(
    'AI_MODEL',
    defaultValue: 'Combo-free',
  );

  final http.Client _httpClient;
  final String baseUrl;
  final String bearerToken;
  final String model;
  final Duration timeout;

  AiChatClient({
    http.Client? httpClient,
    String? baseUrl,
    String? bearerToken,
    String? model,
    this.timeout = const Duration(seconds: 25),
  }) : _httpClient = httpClient ?? http.Client(),
       baseUrl = (baseUrl ?? _defaultBaseUrl).replaceFirst(RegExp(r'/$'), ''),
       bearerToken = bearerToken ?? _defaultToken,
       model = model ?? _defaultModel;

  bool get isConfigured => bearerToken.trim().isNotEmpty;

  Future<String?> complete({
    required String userPrompt,
    String? systemPrompt,
    int maxTokens = 320,
    double temperature = 0.4,
  }) async {
    if (!isConfigured) return null;

    final messages = <Map<String, String>>[
      if (systemPrompt != null && systemPrompt.trim().isNotEmpty)
        {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': userPrompt},
    ];

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $bearerToken',
            },
            body: jsonEncode({
              'model': model,
              'messages': messages,
              'max_tokens': maxTokens,
              'temperature': temperature,
            }),
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final envelope = _decodeEnvelope(utf8.decode(response.bodyBytes));
      if (envelope == null) return null;

      final choices = envelope['choices'];
      if (choices is! List || choices.isEmpty) return null;
      final first = choices.first;
      if (first is! Map) return null;
      final message = first['message'];
      if (message is! Map) return null;
      final content = message['content'];
      if (content is! String || content.trim().isEmpty) return null;
      return content.trim();
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _decodeEnvelope(String body) {
    final trimmedBody = body.trim();
    if (trimmedBody.startsWith('{')) {
      final direct = _tryDecodeObject(trimmedBody);
      if (direct != null) return direct;
    }

    for (final line in body.split('\n')) {
      var payload = line.trim();
      if (payload.isEmpty) continue;
      if (payload.startsWith('data:')) {
        payload = payload.substring(5).trim();
      }
      if (payload.isEmpty || payload == '[DONE]') continue;
      final decoded = _tryDecodeObject(payload);
      if (decoded != null && decoded['choices'] is List) return decoded;
    }

    return null;
  }

  Map<String, dynamic>? _tryDecodeObject(String value) {
    try {
      final decoded = jsonDecode(value);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
