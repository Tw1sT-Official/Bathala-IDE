import 'package:flutter/material.dart';
import '../theme/forge_theme.dart';

/// Lightweight syntax-highlighting TextEditingController for HTML, CSS, JS, JSON, Java, Kotlin, XML.
class SyntaxHighlightController extends TextEditingController {
  String language;

  SyntaxHighlightController({super.text, this.language = 'js'});

  static final RegExp _tokenPattern = RegExp(
    r'(//[^\n]*|/\*[\s\S]*?\*/|<!--[\s\S]*?-->)|' // 1: comments
    r'("(?:\\.|[^"\\])*"|'
    "'(?:\\\\.|[^'\\\\])*'|"
    r'`(?:\\.|[^`\\])*`)|' // 2: strings
    r'(</?[A-Za-z][A-Za-z0-9-]*|/?>)|' // 3: html/xml tags
    r'\b(const|let|var|function|return|if|else|for|while|switch|case|break|continue|class|new|async|await|try|catch|import|export|default|from|true|false|null|undefined|public|private|static|void|int|double|boolean|String|val|fun|override|package)\b|' // 4: keywords
    r'\b(\d+(?:\.\d+)?(?:px|em|rem|vh|vw|%)?)\b', // 5: numbers/units
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final base = style ?? const TextStyle(color: ForgeTheme.textPrimary);
    final src = text;
    if (src.isEmpty || src.length > 25000) {
      return TextSpan(style: base, text: src);
    }

    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final m in _tokenPattern.allMatches(src)) {
      if (m.start > lastEnd) {
        spans.add(TextSpan(text: src.substring(lastEnd, m.start)));
      }
      Color color = ForgeTheme.textPrimary;
      FontStyle? fontStyle;
      FontWeight? fontWeight;

      if (m.group(1) != null) {
        color = ForgeTheme.synComment;
        fontStyle = FontStyle.italic;
      } else if (m.group(2) != null) {
        color = ForgeTheme.synString;
      } else if (m.group(3) != null) {
        color = ForgeTheme.synTag;
      } else if (m.group(4) != null) {
        color = ForgeTheme.synKeyword;
        fontWeight = FontWeight.w600;
      } else if (m.group(5) != null) {
        color = ForgeTheme.synNumber;
      }

      spans.add(TextSpan(
        text: m.group(0),
        style: base.copyWith(
          color: color,
          fontStyle: fontStyle,
          fontWeight: fontWeight,
        ),
      ));
      lastEnd = m.end;
    }

    if (lastEnd < src.length) {
      spans.add(TextSpan(text: src.substring(lastEnd)));
    }

    return TextSpan(style: base, children: spans);
  }
}

class CodeEditorView extends StatefulWidget {
  final SyntaxHighlightController controller;
  final String fileName;
  final double fontSize;
  final bool wordWrap;
  final ValueChanged<String> onChanged;
  final VoidCallback onSave;
  final bool isDirty;

  const CodeEditorView({
    super.key,
    required this.controller,
    required this.fileName,
    required this.fontSize,
    required this.wordWrap,
    required this.onChanged,
    required this.onSave,
    required this.isDirty,
  });

  @override
  State<CodeEditorView> createState() => _CodeEditorViewState();
}

class _CodeEditorViewState extends State<CodeEditorView> {
  final ScrollController _vScroll = ScrollController();
  final ScrollController _gutterScroll = ScrollController();
  final TextEditingController _findCtrl = TextEditingController();
  final TextEditingController _replaceCtrl = TextEditingController();
  bool _showFind = false;

  static const List<String> _quickSymbols = [
    '  ',
    '{',
    '}',
    '(',
    ')',
    '<',
    '>',
    '/',
    '=',
    '"',
    "'",
    ';',
    ':',
    '[',
    ']',
    '.',
  ];

  @override
  void initState() {
    super.initState();
    _vScroll.addListener(() {
      if (_gutterScroll.hasClients && _gutterScroll.offset != _vScroll.offset) {
        _gutterScroll.jumpTo(_vScroll.offset);
      }
    });
  }

  @override
  void dispose() {
    _vScroll.dispose();
    _gutterScroll.dispose();
    _findCtrl.dispose();
    _replaceCtrl.dispose();
    super.dispose();
  }

  void _insertSymbol(String symbol) {
    final c = widget.controller;
    final sel = c.selection;
    final text = c.text;
    final start = sel.start < 0 ? text.length : sel.start;
    final end = sel.end < 0 ? text.length : sel.end;
    final next = text.replaceRange(start, end, symbol);
    c.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
    widget.onChanged(next);
  }

  void _replaceAll() {
    final query = _findCtrl.text;
    if (query.isEmpty) return;
    final updated = widget.controller.text.replaceAll(query, _replaceCtrl.text);
    widget.controller.text = updated;
    widget.onChanged(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Replaced all occurrences of "$query"')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lineCount = '\n'.allMatches(widget.controller.text).length + 1;
    final lineHeight = widget.fontSize * 1.48;

    return Column(
      children: [
        // Mini editor status & Find toggle bar
        Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            color: ForgeTheme.surface,
            border: Border(bottom: BorderSide(color: ForgeTheme.border)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.description_outlined,
                size: 14,
                color: widget.isDirty ? ForgeTheme.warning : ForgeTheme.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                widget.fileName,
                style: const TextStyle(
                  fontSize: 12,
                  color: ForgeTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (widget.isDirty) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: ForgeTheme.warning,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
              const Spacer(),
              Text(
                '$lineCount lines',
                style: const TextStyle(fontSize: 11, color: ForgeTheme.textMuted),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: () => setState(() => _showFind = !_showFind),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Icon(
                    Icons.find_replace,
                    size: 16,
                    color: _showFind ? ForgeTheme.crimson : ForgeTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: widget.onSave,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Icon(
                    Icons.save_outlined,
                    size: 16,
                    color: widget.isDirty ? ForgeTheme.crimson : ForgeTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_showFind)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: ForgeTheme.surfaceAlt,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _findCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      hintText: 'Find...',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _replaceCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      hintText: 'Replace...',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _replaceAll,
                  style: FilledButton.styleFrom(
                    backgroundColor: ForgeTheme.crimson,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                  ),
                  child: const Text('All', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

        // Main Editor with Line Numbers
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Line numbers gutter
              Container(
                width: 42,
                color: ForgeTheme.surface,
                child: IgnorePointer(
                  child: ListView.builder(
                    controller: _gutterScroll,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: lineCount,
                    itemExtent: lineHeight,
                    itemBuilder: (_, idx) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        '${idx + 1}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: widget.fontSize - 1,
                          color: ForgeTheme.textMuted,
                          height: 1.48,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const VerticalDivider(width: 1, thickness: 1, color: ForgeTheme.border),
              Expanded(
                child: SingleChildScrollView(
                  controller: _vScroll,
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: widget.controller,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    autocorrect: false,
                    enableSuggestions: false,
                    smartDashesType: SmartDashesType.disabled,
                    smartQuotesType: SmartQuotesType.disabled,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: widget.fontSize,
                      height: 1.48,
                      color: ForgeTheme.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (val) {
                      setState(() {});
                      widget.onChanged(val);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),

        // Mobile Quick-Symbol Accessory Bar (super user-friendly for phone coding!)
        Container(
          height: 40,
          decoration: const BoxDecoration(
            color: ForgeTheme.surface,
            border: Border(top: BorderSide(color: ForgeTheme.border)),
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            itemCount: _quickSymbols.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final sym = _quickSymbols[idx];
              final label = sym == '  ' ? 'TAB' : sym;
              return InkWell(
                onTap: () => _insertSymbol(sym),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ForgeTheme.surfaceAlt,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: ForgeTheme.border),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ForgeTheme.textPrimary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
