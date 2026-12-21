import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/project_models.dart';

class AiService {
  static const _kProvider = 'ai_provider';
  static const _kApiKey = 'ai_api_key';
  static const _kModel = 'ai_model';
  static const _kCustomEndpoint = 'ai_custom_endpoint';

  Future<AiProviderConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final idx = prefs.getInt(_kProvider) ?? 0;
    final provider = AiProviderType.values[idx.clamp(0, AiProviderType.values.length - 1)];
    final model = prefs.getString(_kModel) ?? AiProviderConfig.defaultModelFor(provider);
    return AiProviderConfig(
      provider: provider,
      apiKey: prefs.getString(_kApiKey) ?? '',
      model: model.isEmpty ? AiProviderConfig.defaultModelFor(provider) : model,
      customEndpoint: prefs.getString(_kCustomEndpoint) ?? '',
    );
  }

  Future<void> saveConfig(AiProviderConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kProvider, config.provider.index);
    await prefs.setString(_kApiKey, config.apiKey.trim());
    await prefs.setString(_kModel, config.model.trim());
    await prefs.setString(_kCustomEndpoint, config.customEndpoint.trim());
  }

  Future<AiMessage> sendPrompt({
    required AiProviderConfig config,
    required String prompt,
    required String activeFileName,
    required Map<String, String> contextFiles,
  }) async {
    if (config.provider != AiProviderType.custom && config.apiKey.trim().isEmpty) {
      throw Exception('No API key set. Tap "Setup Free AI Key" to add a free Gemini, Groq, or OpenRouter key.');
    }

    final fileContextBuffer = StringBuffer();
    for (final entry in contextFiles.entries) {
      fileContextBuffer.writeln('--- FILE: ${entry.key} ---');
      fileContextBuffer.writeln(entry.value);
      fileContextBuffer.writeln();
    }

    final systemPrompt = '''You are BathalaAI, a concise, expert mobile coding assistant inside Bathala IDE (an offline pocket Android IDE).
The user is building a mobile web/Android app that compiles into a real Android APK with optional `window.BathalaBridge.showToast(msg)` and `window.BathalaBridge.vibrate(ms)` native calls.
Active file: $activeFileName.
When providing updated or new file code, ALWAYS put the target filename right after the language tag in the fenced code block like:
```html:index.html
...full updated file code...
```
or
```js:app.js
...full updated file code...
```
Keep explanations short, clear, and beginner-friendly.''';

    final fullUserContent = '${fileContextBuffer.isEmpty ? '' : 'Project files:\n$fileContextBuffer\n'}User request: $prompt';

    String replyText;
    if (config.provider == AiProviderType.gemini) {
      replyText = await _callGemini(config, systemPrompt, fullUserContent);
    } else {
      replyText = await _callOpenAiCompatible(config, systemPrompt, fullUserContent);
    }

    final suggestions = parseCodeSuggestions(replyText, activeFileName);
    return AiMessage(
      isUser: false,
      text: replyText,
      suggestions: suggestions,
    );
  }

  Future<String> _callGemini(
    AiProviderConfig config,
    String systemPrompt,
    String userContent,
  ) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/${config.model}:generateContent?key=${Uri.encodeQueryComponent(config.apiKey)}',
    );
    final resp = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt}
              ]
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': userContent}
                ]
              }
            ],
            'generationConfig': {
              'temperature': 0.35,
            }
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (resp.statusCode != 200) {
      String msg = 'Gemini API error (${resp.statusCode})';
      try {
        final err = jsonDecode(resp.body) as Map<String, dynamic>;
        msg = (err['error']?['message'] as String?) ?? msg;
      } catch (_) {}
      throw Exception(msg);
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('No response returned by Gemini.');
    }
    final parts = candidates[0]['content']?['parts'] as List<dynamic>? ?? const [];
    return parts.map((p) => p['text']?.toString() ?? '').join('\n').trim();
  }

  Future<String> _callOpenAiCompatible(
    AiProviderConfig config,
    String systemPrompt,
    String userContent,
  ) async {
    String endpoint;
    switch (config.provider) {
      case AiProviderType.groq:
        endpoint = 'https://api.groq.com/openai/v1/chat/completions';
        break;
      case AiProviderType.openrouter:
        endpoint = 'https://openrouter.ai/api/v1/chat/completions';
        break;
      case AiProviderType.custom:
        endpoint = config.customEndpoint.trim();
        if (endpoint.isEmpty) {
          throw Exception('Please set a Custom OpenAI-compatible endpoint URL in Settings.');
        }
        break;
      case AiProviderType.gemini:
        endpoint = '';
        break;
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (config.apiKey.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${config.apiKey.trim()}';
    }
    if (config.provider == AiProviderType.openrouter) {
      headers['HTTP-Referer'] = 'https://bathalaide.local';
      headers['X-Title'] = 'Bathala IDE';
    }

    final resp = await http
        .post(
          Uri.parse(endpoint),
          headers: headers,
          body: jsonEncode({
            'model': config.model,
            'temperature': 0.35,
            'messages': [
              {'role': 'system', 'content': systemPrompt},
              {'role': 'user', 'content': userContent},
            ],
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (resp.statusCode != 200) {
      String msg = 'AI API error (${resp.statusCode})';
      try {
        final err = jsonDecode(resp.body) as Map<String, dynamic>;
        msg = (err['error']?['message'] as String?) ?? msg;
      } catch (_) {}
      throw Exception(msg);
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('AI returned an empty response.');
    }
    return (choices[0]['message']?['content']?.toString() ?? '').trim();
  }

  static List<AiCodeSuggestion> parseCodeSuggestions(
    String markdown,
    String fallbackFile,
  ) {
    final regex = RegExp(r'```([a-zA-Z0-9_.-]*)(?::([^\n`]+))?\n([\s\S]*?)```');
    final list = <AiCodeSuggestion>[];
    for (final match in regex.allMatches(markdown)) {
      final lang = (match.group(1) ?? '').trim();
      final explicitFile = match.group(2)?.trim();
      final code = (match.group(3) ?? '').trimRight();
      if (code.isEmpty) continue;

      String? target = explicitFile;
      if (target == null || target.isEmpty) {
        if (lang == 'html') {
          target = 'index.html';
        } else if (lang == 'css') {
          target = 'style.css';
        } else if (lang == 'js' || lang == 'javascript') {
          target = fallbackFile.endsWith('.js') ? fallbackFile : 'app.js';
        } else {
          target = fallbackFile;
        }
      }

      list.add(AiCodeSuggestion(
        language: lang.isEmpty ? 'code' : lang,
        targetFile: target,
        code: code,
      ));
    }
    return list;
  }
}
