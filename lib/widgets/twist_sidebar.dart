import 'package:flutter/material.dart';
import '../theme/forge_theme.dart';

class TwistSidebar extends StatefulWidget {
  final String versionLabel;
  final List<String> projectFiles;
  final String activeFile;
  final int projectCount;
  final ValueChanged<String> onSelectFile;
  final VoidCallback onSwitchProject;
  final VoidCallback onNewProject;
  final VoidCallback onNewFile;
  final VoidCallback onRunPreview;
  final VoidCallback onBuildApk;
  final VoidCallback onOpenConsole;
  final VoidCallback onOpenAiAgent;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenPermissions;
  final VoidCallback onAbout;
  final VoidCallback onShareApp;

  const TwistSidebar({
    super.key,
    required this.versionLabel,
    required this.projectFiles,
    required this.activeFile,
    required this.projectCount,
    required this.onSelectFile,
    required this.onSwitchProject,
    required this.onNewProject,
    required this.onNewFile,
    required this.onRunPreview,
    required this.onBuildApk,
    required this.onOpenConsole,
    required this.onOpenAiAgent,
    required this.onOpenSettings,
    required this.onOpenPermissions,
    required this.onAbout,
    required this.onShareApp,
  });

  @override
  State<TwistSidebar> createState() => _TwistSidebarState();
}

class _TwistSidebarState extends State<TwistSidebar> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  // All accordions MUST start collapsed every single time the Sidebar opens
  bool _openWorkspace = false;
  bool _openBuild = false;
  bool _openAi = false;
  bool _openSettings = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _closeAndRun(VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final matchingFiles = _query.trim().isEmpty
        ? <String>[]
        : widget.projectFiles
            .where((f) => f.toLowerCase().contains(_query.trim().toLowerCase()))
            .toList();

    return Drawer(
      width: 288,
      backgroundColor: const Color(0xFF0A0A10),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          children: [
            // 1. Tw1sT Sidebar Header
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: BoxDecoration(
                color: const Color(0xFF101018),
                border: Border(
                  bottom: BorderSide(
                    color: ForgeTheme.crimson.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Image.asset('assets/app_icon.png', width: 34, height: 34),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'BATHALA IDE',
                      style: TextStyle(
                        color: ForgeTheme.crimson,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1.7,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: ForgeTheme.crimson.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: ForgeTheme.crimson.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      widget.versionLabel,
                      style: const TextStyle(
                        color: ForgeTheme.crimson,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Global Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: TextField(
                controller: _searchCtrl,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search project files...',
                  hintStyle: const TextStyle(color: ForgeTheme.textMuted, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, size: 18, color: ForgeTheme.crimson),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 16, color: ForgeTheme.textSecondary),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: ForgeTheme.surfaceAlt,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: ForgeTheme.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: ForgeTheme.border),
                  ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),

            // 3. Scrollable Menu / Collapsible Accordions
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                children: [
                  if (_query.trim().isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                      child: Text(
                        'SEARCH RESULTS (${matchingFiles.length})',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: ForgeTheme.textMuted,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    if (matchingFiles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'No matching files found.',
                          style: TextStyle(fontSize: 12, color: ForgeTheme.textMuted),
                        ),
                      )
                    else
                      ...matchingFiles.map((f) => _menuItem(
                            icon: Icons.insert_drive_file_outlined,
                            label: f,
                            onTap: () => _closeAndRun(() => widget.onSelectFile(f)),
                          )),
                    const Divider(color: ForgeTheme.border),
                  ],

                  _accordionHeader(
                    title: 'WORKSPACE',
                    expanded: _openWorkspace,
                    badge: '${widget.projectFiles.length}',
                    onTap: () => setState(() => _openWorkspace = !_openWorkspace),
                  ),
                  if (_openWorkspace) ...[
                    _menuItem(
                      icon: Icons.folder_copy_outlined,
                      label: 'Projects',
                      badge: '${widget.projectCount}',
                      onTap: () => _closeAndRun(widget.onSwitchProject),
                    ),
                    _menuItem(
                      icon: Icons.create_new_folder_outlined,
                      label: 'New Project Wizard',
                      onTap: () => _closeAndRun(widget.onNewProject),
                    ),
                    _menuItem(
                      icon: Icons.note_add_outlined,
                      label: 'New File',
                      onTap: () => _closeAndRun(widget.onNewFile),
                    ),
                    ...widget.projectFiles.map(
                      (f) => _menuItem(
                        icon: Icons.code,
                        label: f,
                        selected: f == widget.activeFile,
                        onTap: () => _closeAndRun(() => widget.onSelectFile(f)),
                      ),
                    ),
                  ],

                  _accordionHeader(
                    title: 'BUILD & TOOLS',
                    expanded: _openBuild,
                    onTap: () => setState(() => _openBuild = !_openBuild),
                  ),
                  if (_openBuild) ...[
                    _menuItem(
                      icon: Icons.play_arrow_rounded,
                      label: 'Live Preview',
                      onTap: () => _closeAndRun(widget.onRunPreview),
                    ),
                    _menuItem(
                      icon: Icons.android,
                      label: 'Build & Install APK',
                      onTap: () => _closeAndRun(widget.onBuildApk),
                    ),
                    _menuItem(
                      icon: Icons.terminal_rounded,
                      label: 'Build & JS Console',
                      onTap: () => _closeAndRun(widget.onOpenConsole),
                    ),
                  ],

                  _accordionHeader(
                    title: 'AI ASSISTANT',
                    expanded: _openAi,
                    onTap: () => setState(() => _openAi = !_openAi),
                  ),
                  if (_openAi) ...[
                    _menuItem(
                      icon: Icons.auto_awesome,
                      label: 'BathalaAI Coding Agent',
                      onTap: () => _closeAndRun(widget.onOpenAiAgent),
                    ),
                    _menuItem(
                      icon: Icons.key_outlined,
                      label: 'Free BYOK API Keys',
                      onTap: () => _closeAndRun(widget.onOpenSettings),
                    ),
                  ],

                  _accordionHeader(
                    title: 'SETTINGS',
                    expanded: _openSettings,
                    onTap: () => setState(() => _openSettings = !_openSettings),
                  ),
                  if (_openSettings) ...[
                    _menuItem(
                      icon: Icons.tune,
                      label: 'Editor & AI Settings',
                      onTap: () => _closeAndRun(widget.onOpenSettings),
                    ),
                    _menuItem(
                      icon: Icons.security_outlined,
                      label: 'Permissions Manager',
                      onTap: () => _closeAndRun(widget.onOpenPermissions),
                    ),
                    _menuItem(
                      icon: Icons.info_outline,
                      label: 'About Bathala IDE',
                      onTap: () => _closeAndRun(widget.onAbout),
                    ),
                  ],
                ],
              ),
            ),

            // 4. Pinned Share App Button at Bottom (Tw1sT Standard)
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF101018),
                border: Border(
                  top: BorderSide(
                    color: ForgeTheme.crimson.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
              ),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.share_rounded, color: ForgeTheme.crimson, size: 22),
                title: const Text(
                  'Share Bathala IDE',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
                subtitle: const Text(
                  'Send Bathala IDE APK via Android Share',
                  style: TextStyle(fontSize: 11, color: ForgeTheme.textSecondary),
                ),
                onTap: () => _closeAndRun(widget.onShareApp),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accordionHeader({
    required String title,
    required bool expanded,
    String? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Icon(
              expanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
              size: 16,
              color: ForgeTheme.crimson,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: ForgeTheme.textSecondary,
              ),
            ),
            const Spacer(),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: ForgeTheme.crimson.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: ForgeTheme.crimson,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String label,
    String? badge,
    bool selected = false,
    required VoidCallback onTap,
  }) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -2),
      selected: selected,
      selectedTileColor: ForgeTheme.crimson.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      leading: Icon(
        icon,
        size: 19,
        color: selected ? ForgeTheme.crimson : ForgeTheme.textSecondary,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          color: selected ? Colors.white : ForgeTheme.textPrimary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: ForgeTheme.crimson.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: ForgeTheme.crimson,
                ),
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}
