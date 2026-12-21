import 'package:flutter/material.dart';
import '../models/project_models.dart';
import '../services/ai_service.dart';
import '../services/native_bridge.dart';
import '../theme/forge_theme.dart';

class SettingsScreen extends StatefulWidget {
  final double fontSize;
  final bool autoSave;
  final AiProviderConfig aiConfig;
  final bool focusPermissions;
  final void Function(double fontSize, bool autoSave, AiProviderConfig aiConfig) onSave;

  const SettingsScreen({
    super.key,
    required this.fontSize,
    required this.autoSave,
    required this.aiConfig,
    this.focusPermissions = false,
    required this.onSave,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AiService _aiService = AiService();
  late double _fontSize;
  late bool _autoSave;
  late AiProviderType _provider;
  late TextEditingController _apiKeyCtrl;
  late TextEditingController _modelCtrl;
  late TextEditingController _endpointCtrl;
  bool _obscureKey = true;

  bool _canInstallPackages = false;
  bool _hasStorageAccess = false;
  bool _loadingPerms = true;

  @override
  void initState() {
    super.initState();
    _fontSize = widget.fontSize;
    _autoSave = widget.autoSave;
    _provider = widget.aiConfig.provider;
    _apiKeyCtrl = TextEditingController(text: widget.aiConfig.apiKey);
    _modelCtrl = TextEditingController(text: widget.aiConfig.model);
    _endpointCtrl = TextEditingController(text: widget.aiConfig.customEndpoint);
    _refreshPermissions();
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _modelCtrl.dispose();
    _endpointCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshPermissions() async {
    try {
      final status = await NativeBridge.getPermissionsStatus();
      if (mounted) {
        setState(() {
          _canInstallPackages = status['canInstallPackages'] == true;
          _hasStorageAccess = status['hasStorageAccess'] == true;
          _loadingPerms = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingPerms = false);
    }
  }

  Future<void> _saveAndClose() async {
    final nextAi = AiProviderConfig(
      provider: _provider,
      apiKey: _apiKeyCtrl.text.trim(),
      model: _modelCtrl.text.trim().isEmpty
          ? AiProviderConfig.defaultModelFor(_provider)
          : _modelCtrl.text.trim(),
      customEndpoint: _endpointCtrl.text.trim(),
    );
    await _aiService.saveConfig(nextAi);
    widget.onSave(_fontSize, _autoSave, nextAi);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -400) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Settings & Permissions',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          actions: [
            TextButton.icon(
              onPressed: _saveAndClose,
              icon: const Icon(Icons.check, color: ForgeTheme.crimson, size: 18),
              label: const Text(
                'Save',
                style: TextStyle(color: ForgeTheme.crimson, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.focusPermissions) _buildPermissionsSection(),

            // Free BYOK AI Section
            _sectionHeader('FREE BYOK AI CODING AGENT'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: _cardBox(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Provider',
                    style: TextStyle(fontSize: 12, color: ForgeTheme.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<AiProviderType>(
                    initialValue: _provider,
                    dropdownColor: ForgeTheme.surfaceAlt,
                    decoration: _fieldDeco('Select Provider'),
                    items: const [
                      DropdownMenuItem(
                        value: AiProviderType.gemini,
                        child: Text('Google Gemini (Free — aistudio.google.com)'),
                      ),
                      DropdownMenuItem(
                        value: AiProviderType.groq,
                        child: Text('Groq (Free & Ultra-Fast — console.groq.com)'),
                      ),
                      DropdownMenuItem(
                        value: AiProviderType.openrouter,
                        child: Text('OpenRouter (Free Models — openrouter.ai)'),
                      ),
                      DropdownMenuItem(
                        value: AiProviderType.custom,
                        child: Text('Custom OpenAI / Local Ollama'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _provider = val;
                        _modelCtrl.text = AiProviderConfig.defaultModelFor(val);
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyCtrl,
                    obscureText: _obscureKey,
                    style: const TextStyle(fontSize: 13),
                    decoration: _fieldDeco('API Key (Stored locally on device)').copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureKey ? Icons.visibility : Icons.visibility_off,
                          size: 18,
                        ),
                        onPressed: () => setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _modelCtrl,
                    style: const TextStyle(fontSize: 13),
                    decoration: _fieldDeco('Model Name'),
                  ),
                  if (_provider == AiProviderType.custom) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _endpointCtrl,
                      style: const TextStyle(fontSize: 13),
                      decoration: _fieldDeco(
                        'Endpoint URL (e.g. http://192.168.1.5:11434/v1/chat/completions)',
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Text(
                    'Tip: Google AI Studio (Gemini 2.5 Flash) and Groq both give free API keys with no credit card required.',
                    style: TextStyle(fontSize: 11.5, color: ForgeTheme.textMuted),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            _sectionHeader('EDITOR PREFERENCES'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: _cardBox(),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text('Code Font Size', style: TextStyle(fontSize: 13.5)),
                      const Spacer(),
                      Text(
                        '${_fontSize.round()} px',
                        style: const TextStyle(
                          color: ForgeTheme.crimson,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _fontSize,
                    min: 11,
                    max: 20,
                    divisions: 9,
                    activeColor: ForgeTheme.crimson,
                    onChanged: (v) => setState(() => _fontSize = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: ForgeTheme.crimson,
                    title: const Text('Auto-Save Files', style: TextStyle(fontSize: 13.5)),
                    subtitle: const Text(
                      'Automatically save changes before Run or Build APK',
                      style: TextStyle(fontSize: 11.5, color: ForgeTheme.textMuted),
                    ),
                    value: _autoSave,
                    onChanged: (v) => setState(() => _autoSave = v),
                  ),
                ],
              ),
            ),

            if (!widget.focusPermissions) ...[
              const SizedBox(height: 20),
              _buildPermissionsSection(),
            ],

            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saveAndClose,
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Save Settings'),
              style: FilledButton.styleFrom(
                backgroundColor: ForgeTheme.crimson,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionHeader('PERMISSIONS'),
            const Spacer(),
            IconButton(
              onPressed: _refreshPermissions,
              icon: const Icon(Icons.refresh, size: 17, color: ForgeTheme.textSecondary),
              tooltip: 'Refresh Permission Status',
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: _cardBox(),
          child: _loadingPerms
              ? const Center(child: CircularProgressIndicator(color: ForgeTheme.crimson))
              : Column(
                  children: [
                    _permRow(
                      title: 'Install Unknown Apps',
                      subtitle: 'Required to install APKs you compile directly on this device',
                      granted: _canInstallPackages,
                      onEnable: () async {
                        await NativeBridge.requestInstallPermission();
                        await Future.delayed(const Duration(milliseconds: 500));
                        _refreshPermissions();
                      },
                    ),
                    const Divider(color: ForgeTheme.border, height: 22),
                    _permRow(
                      title: 'Storage / Downloads Export',
                      subtitle: 'Optional: saves a copy of compiled APKs to Downloads/BathalaIDE',
                      granted: _hasStorageAccess,
                      onEnable: () async {
                        await NativeBridge.requestStoragePermission();
                        await Future.delayed(const Duration(milliseconds: 500));
                        _refreshPermissions();
                      },
                    ),
                    const Divider(color: ForgeTheme.border, height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: NativeBridge.openAppSettings,
                        icon: const Icon(Icons.settings_applications_outlined, size: 18),
                        label: const Text('Open Android System App Settings'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ForgeTheme.textPrimary,
                          side: const BorderSide(color: ForgeTheme.border),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _permRow({
    required String title,
    required String subtitle,
    required bool granted,
    required VoidCallback onEnable,
  }) {
    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle : Icons.error_outline,
          color: granted ? ForgeTheme.success : ForgeTheme.warning,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: ForgeTheme.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (granted)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: ForgeTheme.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'GRANTED',
              style: TextStyle(
                color: ForgeTheme.success,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        else
          FilledButton(
            onPressed: onEnable,
            style: FilledButton.styleFrom(
              backgroundColor: ForgeTheme.crimson,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
            ),
            child: const Text('Enable', style: TextStyle(fontSize: 12)),
          ),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.3,
          color: ForgeTheme.textMuted,
        ),
      ),
    );
  }

  BoxDecoration _cardBox() => BoxDecoration(
        color: ForgeTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ForgeTheme.border),
      );

  InputDecoration _fieldDeco(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12, color: ForgeTheme.textSecondary),
        filled: true,
        fillColor: ForgeTheme.surfaceAlt,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ForgeTheme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ForgeTheme.border),
        ),
      );
}
