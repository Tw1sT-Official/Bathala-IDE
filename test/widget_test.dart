import 'package:flutter_test/flutter_test.dart';
import 'package:bathala_ide/services/ai_service.dart';

void main() {
  test('AI code suggestion parser extracts filename and code cleanly', () {
    const sample = '''Here is your updated file:
```html:index.html
<h1>Hello Bathala IDE</h1>
```
''';
    final suggestions = AiService.parseCodeSuggestions(sample, 'app.js');
    expect(suggestions.length, 1);
    expect(suggestions.first.targetFile, 'index.html');
    expect(suggestions.first.code, '<h1>Hello Bathala IDE</h1>');
  });
}
