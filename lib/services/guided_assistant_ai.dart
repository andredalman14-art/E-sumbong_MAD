import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class GuidedAssistantReply {
  const GuidedAssistantReply({required this.reply, required this.fields});

  final String reply;
  final Map<String, String> fields;
}

class GuidedAssistantAi {
  GuidedAssistantAi._();

  static const _defaultModel = 'qwen3.5:2b';
  static Map<String, String> _environment = const {};

  static String get endpoint => _environment['OLLAMA_API_URL'] ?? '';

  static String get model {
    final configuredModel = _environment['OLLAMA_MODEL']?.trim();
    return configuredModel == null || configuredModel.isEmpty
        ? _defaultModel
        : configuredModel;
  }

  static Future<void> loadEnvironment() async {
    try {
      final contents = await rootBundle.loadString('.env');
      final values = <String, String>{};
      for (final line in contents.split('\n')) {
        final separator = line.indexOf('=');
        if (separator <= 0 || line.trimLeft().startsWith('#')) continue;
        values[line.substring(0, separator).trim()] =
            line.substring(separator + 1).trim();
      }
      _environment = values;
    } catch (_) {
      _environment = const {};
    }
  }

  static Future<void>? _warming;
  static bool _ready = false;

  static Future<void> warmUp() => _warming ??= _loadModel();

  static Future<void> _loadModel() async {
    if (!configured) return;
    final client = http.Client();
    try {
      final response = await client.post(Uri.parse(endpoint),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'model': model, 'messages': [], 'stream': false,
          'keep_alive': '10m', 'options': {'num_ctx': 2048}}))
        .timeout(const Duration(minutes: 3));
      _ready = response.statusCode == 200;
    } catch (_) {
      _ready = false;
    } finally {
      client.close();
      _warming = null;
    }
  }

  static bool get configured => endpoint.isNotEmpty;

  static const _format = {
    'type': 'object',
    'properties': {
      'reply': {'type': 'string'},
      'fields': {
        'type': 'object',
        'properties': {
          'description': {'type': 'string'},
          'location': {'type': 'string'},
          'frequency': {'type': 'string'},
          'people': {'type': 'string'},
        },
        'required': ['description', 'location', 'frequency', 'people'],
        'additionalProperties': false,
      },
    },
    'required': ['reply', 'fields'],
    'additionalProperties': false,
  };

  static Future<GuidedAssistantReply?> respond({
    required String question,
    required String answer,
    required List<Map<String, String>> history,
    required Map<String, String> knownAnswers,
    required String language,
  }) async {
    if (!configured) return null;
    if (!_ready) {
      warmUp();
      return null;
    }

    final client = http.Client();
    try {
      final contextAnswers = <String, String>{
        for (final entry in knownAnswers.entries)
          if (entry.key != question && entry.value.trim().isNotEmpty)
            entry.key: _shortContext(entry.value),
      };
      final recentHistory = history
          .take(3)
          .map((message) => {
                'role': message['role'] ?? 'assistant',
                'content': _shortContext(message['content'] ?? ''),
              })
          .toList();
      final response = await client
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': model,
              'stream': false,
              'think': false,
              'keep_alive': '10m',
              'format': _format,
              'options': {
                'temperature': 0.2,
                'num_ctx': 2048,
                'num_predict': 128,
              },
              'messages': [
                {
                  'role': 'system',
                  'content': '''You help prepare a barangay complaint report. Reply in $language with one brief, respectful acknowledgement. Do not ask a question; the app asks the next one. Do not give legal advice, judge anyone, or claim the report was submitted. Extract only missing details clearly stated in the latest answer or recent chat. Never guess. Return empty strings for unknown details and do not repeat the current answer field. Current question: "$question". Earlier answers: ${jsonEncode(contextAnswers)}.''',
                },
                ...recentHistory,
                {'role': 'user', 'content': answer},
              ],
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) return null;
      final envelope = jsonDecode(response.body) as Map<String, dynamic>;
      final message = envelope['message'] as Map<String, dynamic>?;
      final content = message?['content'];
      if (content is! String) return null;

      final result = jsonDecode(content) as Map<String, dynamic>;
      final reply = result['reply'];
      final rawFields = result['fields'];
      if (reply is! String || rawFields is! Map) return null;

      final fields = <String, String>{};
      for (final key in const [
        'description',
        'location',
        'frequency',
        'people',
      ]) {
        final value = rawFields[key];
        if (value is String && value.trim().isNotEmpty) {
          fields[key] = value.trim();
        }
      }

      final trimmedReply = reply.trim();
      if (trimmedReply.isEmpty) return null;
      return GuidedAssistantReply(reply: trimmedReply, fields: fields);
    } catch (_) {
      return null;
    } finally {
      // Close timed-out requests so later answers do not queue behind them.
      client.close();
    }
  }

  static String _shortContext(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= 240) return trimmed;
    return '${trimmed.substring(0, 237).trimRight()}…';
  }
}
