import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

void main() async {
  final envFile = File('.env');
  if (!envFile.existsSync()) {
    print('.env file not found');
    return;
  }
  
  final lines = envFile.readAsLinesSync();
  String? apiKey;
  for (final line in lines) {
    if (line.startsWith('GEMINI_API_KEY=')) {
      apiKey = line.substring('GEMINI_API_KEY='.length);
      break;
    }
  }

  if (apiKey == null || apiKey.isEmpty || apiKey == 'your_gemini_api_key_here') {
    print('Invalid API key in .env');
    return;
  }

  final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models');
  final response = await http.get(url, headers: {
    'x-goog-api-key': apiKey,
  });

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    final models = data['models'] as List;
    print('Available Models:');
    for (var model in models) {
      print('- \${model["name"]} (Supported methods: \${model["supportedGenerationMethods"]})');
    }
  } else {
    print('Failed to list models.');
    print('Status Code:');
    print(response.statusCode);
    print('Response:');
    print(response.body);
  }
}
