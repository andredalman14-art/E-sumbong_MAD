import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_language.dart';

class TranslationService {
  TranslationService._();

  static final instance = TranslationService._();
  static const _apiKey = String.fromEnvironment('GOOGLE_TRANSLATE_API_KEY');
  final _cache = <String, String>{};

  Future<String> translate(String value, AppLanguage language) async {
    final decoded = _decode(value);
    if (decoded.isEmpty || language == AppLanguage.english || _apiKey.isEmpty) {
      return decoded;
    }
    final key = '${language.name}:$decoded';
    final cached = _cache[key];
    if (cached != null) return cached;
    try {
      final response = await http.post(
        Uri.https('translation.googleapis.com', '/language/translate/v2',
            {'key': _apiKey}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'q': [decoded],
          'target': language == AppLanguage.tagalog ? 'tl' : 'ceb',
          'format': 'text',
        }),
      );
      if (response.statusCode != 200) return decoded;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final translations =
          ((body['data'] as Map?)?['translations'] as List?) ?? [];
      final translated = translations.isNotEmpty
          ? (translations.first as Map)['translatedText']?.toString()
          : null;
      final result = translated == null || translated.isEmpty
          ? decoded
          : _decode(translated);
      _cache[key] = result;
      return result;
    } catch (_) {
      return decoded;
    }
  }

  Future<Map<String, String>> translateAll(
      Iterable<String> values, AppLanguage language) async {
    final unique =
        values.map(_decode).where((value) => value.isNotEmpty).toSet();
    final results = await Future.wait(unique.map(
        (value) async => MapEntry(value, await translate(value, language))));
    return Map.fromEntries(results);
  }

  String _decode(String value) {
    try {
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }
}
