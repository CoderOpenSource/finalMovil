import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class OpenAIClient {
  OpenAIClient._();
  static final OpenAIClient instance = OpenAIClient._();

  String get _apiKey => dotenv.env['OPENAI_API_KEY'] ?? '';
  String get _model  => dotenv.env['OPENAI_MODEL'] ?? 'gpt-4o-mini';

  Future<String> chat(String systemPrompt, String userPrompt) async {
    if (_apiKey.isEmpty) {
      throw Exception('Falta OPENAI_API_KEY en .env');
    }

    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final res = await http.post(
      uri,
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        'temperature': 0.1,
      }),
    );

    if (res.statusCode >= 400) {
      throw Exception('Error OpenAI: ${res.statusCode} ${res.body}');
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final content = data['choices']?[0]?['message']?['content'];
    if (content is! String) {
      throw Exception('Respuesta inesperada de OpenAI');
    }
    return content;
  }
}
