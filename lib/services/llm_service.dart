import 'dart:convert';

import 'package:http/http.dart' as http;

class LLMService {
  static const String _apiUrl = String.fromEnvironment(
    'LLM_API_URL',
    defaultValue: '',
  );
  static const String _apiKey = String.fromEnvironment(
    'LLM_API_KEY',
    defaultValue: '',
  );
  static const String _model = String.fromEnvironment(
    'LLM_MODEL',
    defaultValue: 'gpt-4o-mini',
  );

  static bool get isConfigured => _apiUrl.isNotEmpty && _apiKey.isNotEmpty;

  static Future<String> getRecommendation({required String prompt}) async {
    if (!isConfigured) {
      throw Exception('LLM API belum dikonfigurasi.');
    }

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {
            'role': 'system',
            'content':
                'Kamu adalah asisten mobilitas MaRent. Jawaban harus praktis, singkat, dan dalam bahasa Indonesia.',
          },
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.7,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('LLM request gagal: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    final content = decoded['choices']?[0]?['message']?['content'];
    if (content == null || content.toString().trim().isEmpty) {
      throw Exception('Respon LLM kosong.');
    }

    return content.toString().trim();
  }
}
