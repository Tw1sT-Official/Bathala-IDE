import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/project_models.dart';
import '../services/ai_service.dart';
import '../services/native_bridge.dart';
import '../services/project_service.dart';
import '../theme/forge_theme.dart';
import '../widgets/ai_agent_panel.dart';
import '../widgets/code_editor_view.dart';
import '../widgets/live_preview_view.dart';
import '../widgets/twist_sidebar.dart';
import 'settings_screen.dart';

class IdeHomeScreen extends StatefulWidget {
  const IdeHomeScreen({super.key});

  @override
  State<IdeHomeScreen> createState() => _IdeHomeScreenState();
}

class _IdeHomeScreenState extends State<IdeHomeScreen> {
  static const String _versionLabel = 'v0.1.1';

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ProjectService _projectService = ProjectService();
  final AiService _aiService = AiService();
  final SyntaxHighlightController _codeCtrl = SyntaxHighlightController();

  List<ForgeProject> _projects = [];
  ForgeProject? _activeProject;
  List<String> _files = [];
  String _activeFile = '';
  bool _isDirty = false;
  bool _loading = true;
  bool _buildingApk = false;

  int _tabIndex = 0; // 0: Code, 1: Preview, 2: AI, 3: Console
  double _fontSize = 13.5;
  bool _autoSave = true;
  AiProviderConfig _aiConfig = const AiProviderConfig(
    provider: AiProviderType.gemini,
    apiKey: '',
    model: 'gemini-2.5-flash',
  );

  final List<ConsoleEntry> _console = [];
  BuildOutput? _lastBuild;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    _fontSize = prefs.getDouble('editor_font_size') ?? 13.5;
    _autoSave = prefs.getBool('editor_auto_save') ?? true;
    _aiConfig = await _aiService.loadConfig();

    var projects = await _projectService.listProjects();
    if (projects.isEmpty) {
      final starter = await _projectService.createProject(
        name: 'My First App',
        packageName: 'com.bathalaide.myfirstapp',
        template: ProjectService.templates.first,
      );
      projects = [starter];
      _addLog('info', 'Created starter project "My First App". Tap Run or APK anytime!');
    }

    _projects = projects;
    await _openProject(projects.first);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openProject(ForgeProject project) async {
    if (_isDirty && _activeProject != null && _activeFile.isNotEmpty) {
      await _saveCurrentFile();
    }
    final files = await _projectService.listProjectFiles(project);
    final firstFile = files.isNotEmpty ? files.first : '';
    final content = firstFile.isNotEmpty
        ? await _projectService.readFile(project, firstFile)
        : '';

    _codeCtrl.language = _langFor(firstFile);
    _codeCtrl.text = content;

    if (mounted) {
      setState(() {
        _activeProject = project;
        _files = files;
        _activeFile = firstFile;
        _isDirty = false;
      });
    }
  }

  Future<void> _openFile(String relPath) async {
    final project = _activeProject;
    if (project == null) return;
    if (_isDirty && _activeFile.isNotEmpty) {
      await _saveCurrentFile();
    }
    final content = await _projectService.readFile(project, relPath);
    _codeCtrl.language = _langFor(relPath);
    _codeCtrl.text = content;
    if (mounted) {
      setState(() {
        _activeFile = relPath;
        _isDirty = false;
        _tabIndex = 0;
      });
    }
  }

  Future<void> _saveCurrentFile() async {
    final project = _activeProject;
    if (project == null || _activeFile.isEmpty) return;
    await _projectService.writeFile(project, _activeFile, _codeCtrl.text);
    if (mounted) setState(() => _isDirty = false);
  }

  void _addLog(String level, String message) {
    if (!mounted) return;
    setState(() {
      _console.add(ConsoleEntry(level: level, message: message));
      if (_console.length > 250) {
        _console.removeAt(0);
      }
    });
  }

  String _langFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.html') || lower.endsWith('.xml')) return 'html';
    if (lower.endsWith('.css')) return 'css';
    if (lower.endsWith('.json')) return 'json';
    return 'js';
  }

  Future<void> _runPreview() async {
    if (_autoSave || _isDirty) {
      await _saveCurrentFile();
    }
    if (!mounted) return;
    if (mounted) setState(() => _tabIndex = 1);
  }

  Future<void> _showBuildApkDialog() async {
    final project = _activeProject;
    if (project == null) return;
    if (_autoSave || _isDirty) {
      await _saveCurrentFile();
    }
    if (!mounted) return;

    final nameCtrl = TextEditingController(text: project.name);
    final pkgCtrl = TextEditingController(text: project.packageName);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.android, color: ForgeTheme.crimson, size: 22),
            SizedBox(width: 8),
            Text('Build Offline APK', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Compiles your project into a standalone, v2-signed Android APK 100% offline on this device.',
              style: TextStyle(fontSize: 12.5, color: ForgeTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'App Display Name',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pkgCtrl,
              decoration: const InputDecoration(
                labelText: 'Package ID (e.g. com.bathalaide.myapp)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.bolt, size: 17),
            label: const Text('Build APK'),
            style: FilledButton.styleFrom(backgroundColor: ForgeTheme.crimson),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final updated = project.copyWith(
      name: nameCtrl.text.trim().isEmpty ? project.name : nameCtrl.text.trim(),
      packageName: pkgCtrl.text.trim().isEmpty ? project.packageName : pkgCtrl.text.trim(),
      updatedAt: DateTime.now(),
    );
    await _projectService.updateProjectMeta(updated);
    setState(() {
      _activeProject = updated;
      _buildingApk = true;
      _tabIndex = 3;
    });
    _addLog('build', 'Starting offline APK build for "${updated.name}"...');

    try {
      final result = await NativeBridge.buildApk(
        projectDir: updated.directoryPath,
        appName: updated.name,
        packageName: updated.packageName,
      );
      for (final line in result.logs) {
        _addLog('build', line);
      }
      _addLog('success', 'APK ready: ${result.appName} (${(result.sizeBytes / 1024).toStringAsFixed(1)} KB)');
      if (mounted) {
        setState(() {
          _lastBuild = result;
          _buildingApk = false;
        });
        _showBuildSuccessDialog(result);
      }
    } catch (e) {
      _addLog('error', 'Build failed: $e');
      if (mounted) {
        setState(() => _buildingApk = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Build failed: $e')),
        );
      }
    }
  }

  Future<void> _showBuildSuccessDialog(BuildOutput out) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: ForgeTheme.success, size: 22),
            SizedBox(width: 8),
            Text('APK Built Successfully!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('App Name', out.appName),
            _kv('Package ID', out.packageName),
            _kv('APK Size', '${(out.sizeBytes / 1024).toStringAsFixed(1)} KB'),
            _kv('Build Time', '${out.durationMs} ms (Offline)'),
            _kv('Files Bundled', '${out.fileCount}'),
            if (out.downloadsPath != null) ...[
              const SizedBox(height: 8),
              Text(
                'Saved copy to Downloads/BathalaIDE/',
                style: const TextStyle(fontSize: 11.5, color: ForgeTheme.success),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          OutlinedButton.icon(
            onPressed: () => NativeBridge.shareApk(out.apkPath, title: 'Share ${out.appName} APK'),
            icon: const Icon(Icons.share, size: 16),
            label: const Text('Share'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final res = await NativeBridge.installApk(out.apkPath);
              if (res == 'NEEDS_PERMISSION' && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Enable "Allow from this source", then tap Install APK again.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.install_mobile, size: 16),
            label: const Text('Install APK'),
            style: FilledButton.styleFrom(backgroundColor: ForgeTheme.crimson),
          ),
        ],
      ),
    );
  }

  Future<void> _showNewProjectWizard() async {
    final nameCtrl = TextEditingController();
    final pkgCtrl = TextEditingController();
    ProjectTemplate selected = ProjectService.templates.first;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('New Project Wizard', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'App Name (e.g. Pocket Calc)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) {
                      final slug = v.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
                      if (slug.isNotEmpty) {
                        pkgCtrl.text = 'com.bathalaide.$slug';
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pkgCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Package ID',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'CHOOSE A STARTER TEMPLATE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: ForgeTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...ProjectService.templates.map((tpl) {
                    final isSel = tpl.id == selected.id;
                    return GestureDetector(
                      onTap: () => setModal(() => selected = tpl),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSel
                              ? ForgeTheme.crimson.withValues(alpha: 0.14)
                              : ForgeTheme.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSel ? ForgeTheme.crimson : ForgeTheme.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tpl.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tpl.subtitle,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: ForgeTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: ForgeTheme.crimson.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                tpl.badge,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: ForgeTheme.crimson,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: ForgeTheme.crimson),
              child: const Text('Create Project'),
            ),
          ],
        ),
      ),
    );

    if (created != true) return;
    final proj = await _projectService.createProject(
      name: nameCtrl.text.trim().isEmpty ? selected.title : nameCtrl.text.trim(),
      packageName: pkgCtrl.text.trim(),
      template: selected,
    );
    _projects = await _projectService.listProjects();
    await _openProject(proj);
    _addLog('info', 'Created project "${proj.name}" from ${selected.title}.');
  }

  Future<void> _showProjectSwitcher() async {
    _projects = await _projectService.listProjects();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: ForgeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text(
                    'Your Projects',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showNewProjectWizard();
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('New', style: TextStyle(fontSize: 12)),
                    style: FilledButton.styleFrom(backgroundColor: ForgeTheme.crimson),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _projects.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, idx) {
                    final p = _projects[idx];
                    final isCurrent = p.id == _activeProject?.id;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isCurrent ? ForgeTheme.crimson : ForgeTheme.border,
                        ),
                      ),
                      tileColor: ForgeTheme.surfaceAlt,
                      leading: Icon(
                        Icons.folder_special,
                        color: isCurrent ? ForgeTheme.crimson : ForgeTheme.textSecondary,
                      ),
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        p.packageName,
                        style: const TextStyle(fontSize: 11.5, color: ForgeTheme.textMuted),
                      ),
                      trailing: _projects.length > 1
                          ? IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: ForgeTheme.textMuted),
                              onPressed: () async {
                                await _projectService.deleteProject(p);
                                _projects = await _projectService.listProjects();
                                if (isCurrent && _projects.isNotEmpty) {
                                  await _openProject(_projects.first);
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                            )
                          : null,
                      onTap: () async {
                        Navigator.pop(ctx);
                        await _openProject(p);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showNewFileDialog() async {
    final project = _activeProject;
    if (project == null) return;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New File', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. utils.js, game.css, about.html',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: ForgeTheme.crimson),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final name = ctrl.text.trim().replaceAll('\\', '/');
    if (name.isEmpty) return;
    await _projectService.writeFile(project, name, '// $name\n');
    final files = await _projectService.listProjectFiles(project);
    setState(() => _files = files);
    await _openFile(name);
  }

  Future<void> _openSettings({bool focusPermissions = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          fontSize: _fontSize,
          autoSave: _autoSave,
          aiConfig: _aiConfig,
          focusPermissions: focusPermissions,
          onSave: (fontSize, autoSave, aiConfig) async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setDouble('editor_font_size', fontSize);
            await prefs.setBool('editor_auto_save', autoSave);
            if (mounted) {
              setState(() {
                _fontSize = fontSize;
                _autoSave = autoSave;
                _aiConfig = aiConfig;
              });
            }
          },
        ),
      ),
    );
  }

  Future<void> _showAboutDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Image.asset('assets/app_icon.png', width: 30, height: 30),
            const SizedBox(width: 10),
            const Text('Bathala IDE $_versionLabel', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/twist_logo.png', height: 60),
            const SizedBox(height: 12),
            const Text(
              'Modern Offline Pocket Android IDE by Tw1sT.\n\n'
              '• Edit HTML/CSS/JS apps with syntax highlighting & quick-symbol toolbar\n'
              '• Preview offline with live console logs\n'
              '• Build & v2-sign standalone installable Android APKs 100% offline\n'
              '• Free BYOK AI Coding Agent (Gemini, Groq, OpenRouter, or local Ollama)',
              style: TextStyle(fontSize: 13, height: 1.45, color: ForgeTheme.textSecondary),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(backgroundColor: ForgeTheme.crimson),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<Map<String, String>> _loadAiContextFiles(bool includeAll) async {
    final project = _activeProject;
    if (project == null) return {};
    if (_isDirty) await _saveCurrentFile();

    final map = <String, String>{};
    if (!includeAll) {
      if (_activeFile.isNotEmpty) {
        map[_activeFile] = _codeCtrl.text;
      }
      return map;
    }

    for (final f in _files) {
      final content = f == _activeFile
          ? _codeCtrl.text
          : await _projectService.readFile(project, f);
      map[f] = content;
    }
    return map;
  }

  Future<void> _applyAiCode(String fileName, String code) async {
    final project = _activeProject;
    if (project == null) return;
    await _projectService.writeFile(project, fileName, code);
    final files = await _projectService.listProjectFiles(project);
    setState(() => _files = files);
    await _openFile(fileName);
    _addLog('info', 'BathalaAI updated $fileName');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawerEdgeDragWidth: 42,
      drawer: TwistSidebar(
        versionLabel: _versionLabel,
        projectFiles: _files,
        activeFile: _activeFile,
        projectCount: _projects.length,
        onSelectFile: _openFile,
        onSwitchProject: _showProjectSwitcher,
        onNewProject: _showNewProjectWizard,
        onNewFile: _showNewFileDialog,
        onRunPreview: _runPreview,
        onBuildApk: _showBuildApkDialog,
        onOpenConsole: () => setState(() => _tabIndex = 3),
        onOpenAiAgent: () => setState(() => _tabIndex = 2),
        onOpenSettings: () => _openSettings(),
        onOpenPermissions: () => _openSettings(focusPermissions: true),
        onAbout: _showAboutDialog,
        onShareApp: () async {
          final messenger = ScaffoldMessenger.of(context);
          try {
            await NativeBridge.shareSelfApk();
          } catch (e) {
            messenger.showSnackBar(
              SnackBar(content: Text('Share failed: $e')),
            );
          }
        },
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: ForgeTheme.crimson))
            : Column(
                children: [
                  // Top IDE Header Bar
                  Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: const BoxDecoration(
                      color: ForgeTheme.surface,
                      border: Border(bottom: BorderSide(color: ForgeTheme.border)),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.menu_rounded, color: ForgeTheme.textPrimary),
                          tooltip: 'Open Sidebar',
                          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: _showProjectSwitcher,
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _activeProject?.name ?? 'Bathala IDE',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.unfold_more,
                                        size: 14,
                                        color: ForgeTheme.textMuted,
                                      ),
                                    ],
                                  ),
                                  Text(
                                    _activeProject?.packageName ?? '',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: ForgeTheme.textMuted,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _runPreview,
                          tooltip: 'Run Live Preview',
                          icon: const Icon(Icons.play_arrow_rounded, color: ForgeTheme.success, size: 26),
                        ),
                        const SizedBox(width: 2),
                        FilledButton.icon(
                          onPressed: _buildingApk ? null : _showBuildApkDialog,
                          icon: _buildingApk
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.android, size: 16),
                          label: const Text('APK', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                          style: FilledButton.styleFrom(
                            backgroundColor: ForgeTheme.crimson,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                            minimumSize: const Size(0, 34),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Open File Tabs Bar (visible on Code tab)
                  if (_tabIndex == 0)
                    Container(
                      height: 38,
                      color: ForgeTheme.bg,
                      child: Row(
                        children: [
                          Expanded(
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              itemCount: _files.length,
                              itemBuilder: (_, idx) {
                                final file = _files[idx];
                                final selected = file == _activeFile;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: InkWell(
                                    onTap: () => _openFile(file),
                                    onLongPress: _files.length > 1
                                        ? () => _confirmDeleteFile(file)
                                        : null,
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? ForgeTheme.crimson.withValues(alpha: 0.16)
                                            : ForgeTheme.surfaceAlt,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: selected ? ForgeTheme.crimson : ForgeTheme.border,
                                        ),
                                      ),
                                      child: Text(
                                        file,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                          color: selected ? Colors.white : ForgeTheme.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          IconButton(
                            onPressed: _showNewFileDialog,
                            tooltip: 'New File',
                            icon: const Icon(Icons.add, size: 19, color: ForgeTheme.crimson),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          ),
                        ],
                      ),
                    ),

                  // Main Workspace Body
                  Expanded(
                    child: IndexedStack(
                      index: _tabIndex,
                      children: [
                        // 0: Code Editor
                        CodeEditorView(
                          controller: _codeCtrl,
                          fileName: _activeFile,
                          fontSize: _fontSize,
                          wordWrap: true,
                          isDirty: _isDirty,
                          onChanged: (_) {
                            if (!_isDirty) setState(() => _isDirty = true);
                          },
                          onSave: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await _saveCurrentFile();
                            messenger.showSnackBar(
                              SnackBar(content: Text('Saved $_activeFile')),
                            );
                          },
                        ),

                        // 1: Offline Live Preview
                        _activeProject == null
                            ? const SizedBox.shrink()
                            : LivePreviewView(
                                projectDir: _activeProject!.directoryPath,
                                onBuildApk: _showBuildApkDialog,
                                onConsoleLog: _addLog,
                              ),

                        // 2: Free BYOK AI Coding Agent
                        AiAgentPanel(
                          config: _aiConfig,
                          activeFileName: _activeFile,
                          loadContextFiles: _loadAiContextFiles,
                          onApplyCode: _applyAiCode,
                          onOpenAiSettings: () => _openSettings(),
                        ),

                        // 3: Build & JS Console
                        _buildConsoleTab(),
                      ],
                    ),
                  ),

                  // Clean 4-Tab Bottom Navigation Bar
                  Container(
                    height: 54,
                    decoration: const BoxDecoration(
                      color: ForgeTheme.surface,
                      border: Border(top: BorderSide(color: ForgeTheme.border)),
                    ),
                    child: Row(
                      children: [
                        _navBtn(0, Icons.code_rounded, 'Code'),
                        _navBtn(1, Icons.phone_android_rounded, 'Preview'),
                        _navBtn(2, Icons.auto_awesome, 'BathalaAI'),
                        _navBtn(3, Icons.terminal_rounded, 'Console'),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildConsoleTab() {
    return Column(
      children: [
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            color: ForgeTheme.surface,
            border: Border(bottom: BorderSide(color: ForgeTheme.border)),
          ),
          child: Row(
            children: [
              const Icon(Icons.terminal_rounded, size: 16, color: ForgeTheme.crimson),
              const SizedBox(width: 8),
              const Text(
                'BUILD & RUNTIME CONSOLE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: ForgeTheme.textSecondary,
                ),
              ),
              const Spacer(),
              if (_lastBuild != null)
                TextButton.icon(
                  onPressed: () => NativeBridge.installApk(_lastBuild!.apkPath),
                  icon: const Icon(Icons.install_mobile, size: 15, color: ForgeTheme.success),
                  label: const Text('Install Last APK', style: TextStyle(fontSize: 11.5, color: ForgeTheme.success)),
                ),
              IconButton(
                onPressed: () => setState(() => _console.clear()),
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                tooltip: 'Clear Console',
              ),
            ],
          ),
        ),
        Expanded(
          child: _console.isEmpty
              ? const Center(
                  child: Text(
                    'Console is clean. Run Preview or Build APK to see logs.',
                    style: TextStyle(fontSize: 12.5, color: ForgeTheme.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _console.length,
                  itemBuilder: (_, idx) {
                    final entry = _console[idx];
                    Color color = ForgeTheme.textSecondary;
                    if (entry.level == 'error') color = ForgeTheme.crimson;
                    if (entry.level == 'warn') color = ForgeTheme.warning;
                    if (entry.level == 'success') color = ForgeTheme.success;
                    if (entry.level == 'build' || entry.level == 'info') color = ForgeTheme.info;
                    final t =
                        '${entry.timestamp.hour.toString().padLeft(2, '0')}:${entry.timestamp.minute.toString().padLeft(2, '0')}:${entry.timestamp.second.toString().padLeft(2, '0')}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: SelectableText(
                        '[$t] ${entry.message}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: color,
                          height: 1.35,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _navBtn(int index, IconData icon, String label) {
    final active = _tabIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () async {
          if (index == 1) {
            await _runPreview();
          } else {
            setState(() => _tabIndex = index);
          }
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: active ? ForgeTheme.crimson : ForgeTheme.textMuted,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active ? ForgeTheme.crimson : ForgeTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteFile(String file) async {
    final project = _activeProject;
    if (project == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete File?'),
        content: Text('Delete "$file" from ${project.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: ForgeTheme.crimson),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _projectService.deleteFile(project, file);
    final files = await _projectService.listProjectFiles(project);
    setState(() => _files = files);
    if (_activeFile == file && files.isNotEmpty) {
      await _openFile(files.first);
    }
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Text('$k: ', style: const TextStyle(fontSize: 12.5, color: ForgeTheme.textMuted)),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
