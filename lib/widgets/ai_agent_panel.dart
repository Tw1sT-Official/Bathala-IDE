import 'package:flutter/material.dart';
import '../models/project_models.dart';
import '../services/ai_service.dart';
import '../theme/forge_theme.dart';

class AiAgentPanel extends StatefulWidget {
  final AiProviderConfig config;
  final String activeFileName;
  final Future<Map<String, String>> Function(bool includeAll) loadContextFiles;
  final Future<void> Function(String fileName, String code) onApplyCode;
  final VoidCallback onOpenAiSettings;

  const AiAgentPanel({
    super.key,
    required this.config,
    required this.activeFileName,
    required this.loadContextFiles,
    required this.onApplyCode,
    required this.onOpenAiSettings,
  });

  @override
  State<AiAgentPanel> createState() => _AiAgentPanelState();
}

class _AiAgentPanelState extends State<AiAgentPanel> {
  final AiService _aiService = AiService();
  final TextEditingController _promptCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<AiMessage> _messages = [];
  bool _sending = false;
  bool _includeAllFiles = true;

  static const List<String> _quickChips = [
    'Improve the UI design',
    'Fix any bugs or errors',
    'Add a cool new feature',
    'Explain this code simply',
  ];

  @override
  void dispose() {
    _promptCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _promptCtrl.text).trim();
    if (text.isEmpty || _sending) return;

    if (preset == null) _promptCtrl.clear();
    setState(() {
      _messages.add(AiMessage(isUser: true, text: text));
      _sending = true;
    });
    _scrollToBottom();

    try {
      final files = await widget.loadContextFiles(_includeAllFiles);
      final reply = await _aiService.sendPrompt(
        config: widget.config,
        prompt: text,
        activeFileName: widget.activeFileName,
        contextFiles: files,
      );
      if (mounted) {
        setState(() {
          _messages.add(reply);
          _sending = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(AiMessage(
            isUser: false,
            text: 'Error: ${e.toString().replaceFirst('Exception: ', '')}',
          ));
          _sending = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = widget.config.provider == AiProviderType.custom ||
        widget.config.apiKey.trim().isNotEmpty;

    return Column(
      children: [
        // Top AI Provider Status Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: const BoxDecoration(
            color: ForgeTheme.surface,
            border: Border(bottom: BorderSide(color: ForgeTheme.border)),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome, size: 16, color: ForgeTheme.crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.config.displayName,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      widget.config.model,
                      style: const TextStyle(fontSize: 10, color: ForgeTheme.textMuted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              FilterChip(
                label: Text(
                  _includeAllFiles ? 'All Files' : 'Active File',
                  style: const TextStyle(fontSize: 11),
                ),
                selected: _includeAllFiles,
                selectedColor: ForgeTheme.crimson.withValues(alpha: 0.2),
                checkmarkColor: ForgeTheme.crimson,
                visualDensity: VisualDensity.compact,
                onSelected: (v) => setState(() => _includeAllFiles = v),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: widget.onOpenAiSettings,
                icon: const Icon(Icons.key_outlined, size: 18),
                tooltip: 'Configure Free AI Key',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ),

        // Chat / Onboarding Body
        Expanded(
          child: _messages.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!hasKey)
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: ForgeTheme.crimson.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: ForgeTheme.crimson.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.bolt, color: ForgeTheme.crimson, size: 18),
                                SizedBox(width: 6),
                                Text(
                                  'Free BYOK AI Coding Agent',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Use Google Gemini, Groq, or OpenRouter for FREE with your own API key (no credit card needed). Code edits apply in 1 tap!',
                              style: TextStyle(fontSize: 12.5, color: ForgeTheme.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: widget.onOpenAiSettings,
                              icon: const Icon(Icons.key, size: 16),
                              label: const Text('Setup Free API Key'),
                              style: FilledButton.styleFrom(
                                backgroundColor: ForgeTheme.crimson,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Text(
                      'QUICK ACTIONS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                        color: ForgeTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _quickChips
                          .map((c) => ActionChip(
                                label: Text(c, style: const TextStyle(fontSize: 12)),
                                backgroundColor: ForgeTheme.surfaceAlt,
                                side: const BorderSide(color: ForgeTheme.border),
                                onPressed: () => _send(c),
                              ))
                          .toList(),
                    ),
                  ],
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (_, idx) {
                    if (idx == _messages.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: ForgeTheme.crimson,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'BathalaAI is coding...',
                              style: TextStyle(fontSize: 12, color: ForgeTheme.textSecondary),
                            ),
                          ],
                        ),
                      );
                    }
                    final msg = _messages[idx];
                    return Align(
                      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 520),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? ForgeTheme.crimson.withValues(alpha: 0.16)
                              : ForgeTheme.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: msg.isUser
                                ? ForgeTheme.crimson.withValues(alpha: 0.45)
                                : ForgeTheme.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectableText(
                              msg.text,
                              style: const TextStyle(fontSize: 13, height: 1.45),
                            ),
                            if (msg.suggestions.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: msg.suggestions.map((s) {
                                  final target = s.targetFile ?? widget.activeFileName;
                                  return FilledButton.icon(
                                    onPressed: () async {
                                      await widget.onApplyCode(target, s.code);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Applied AI code to $target')),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.check_circle_outline, size: 15),
                                    label: Text(
                                      'Apply to $target',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: ForgeTheme.crimson,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Input Bar
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          decoration: const BoxDecoration(
            color: ForgeTheme.surface,
            border: Border(top: BorderSide(color: ForgeTheme.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promptCtrl,
                  minLines: 1,
                  maxLines: 3,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Ask BathalaAI to build, edit, or fix...',
                    hintStyle: const TextStyle(color: ForgeTheme.textMuted),
                    filled: true,
                    fillColor: ForgeTheme.surfaceAlt,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: ForgeTheme.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: ForgeTheme.border),
                    ),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : () => _send(),
                style: IconButton.styleFrom(backgroundColor: ForgeTheme.crimson),
                icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
