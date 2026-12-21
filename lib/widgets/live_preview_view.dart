import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../theme/forge_theme.dart';

class LivePreviewView extends StatefulWidget {
  final String projectDir;
  final VoidCallback onBuildApk;
  final void Function(String level, String message) onConsoleLog;

  const LivePreviewView({
    super.key,
    required this.projectDir,
    required this.onBuildApk,
    required this.onConsoleLog,
  });

  @override
  State<LivePreviewView> createState() => _LivePreviewViewState();
}

class _LivePreviewViewState extends State<LivePreviewView> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _missingIndex = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(ForgeTheme.bg)
      ..addJavaScriptChannel(
        'BathalaConsole',
        onMessageReceived: (msg) {
          final raw = msg.message;
          final sep = raw.indexOf('|');
          if (sep > 0) {
            widget.onConsoleLog(raw.substring(0, sep), raw.substring(sep + 1));
          } else {
            widget.onConsoleLog('log', raw);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) async {
            await _injectBridgeAndConsole();
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (err) {
            widget.onConsoleLog('error', 'WebView error: ${err.description}');
          },
        ),
      );
    _loadProject();
  }

  @override
  void didUpdateWidget(covariant LivePreviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectDir != widget.projectDir) {
      _loadProject();
    }
  }

  Future<void> _loadProject() async {
    final indexFile = File('${widget.projectDir}${Platform.pathSeparator}index.html');
    if (!await indexFile.exists()) {
      if (mounted) {
        setState(() {
          _missingIndex = true;
          _loading = false;
        });
      }
      return;
    }
    if (mounted) setState(() => _missingIndex = false);
    await _controller.loadFile(indexFile.path);
  }

  Future<void> _injectBridgeAndConsole() async {
    const js = r'''
      (function() {
        if (window.__forgeHooked) return;
        window.__forgeHooked = true;
        function send(lvl, args) {
          try {
            var msg = Array.prototype.slice.call(args).map(function(a) {
              return typeof a === 'object' ? JSON.stringify(a) : String(a);
            }).join(' ');
            BathalaConsole.postMessage(lvl + '|' + msg);
          } catch (e) {}
        }
        ['log', 'warn', 'error'].forEach(function(lvl) {
          var orig = console[lvl];
          console[lvl] = function() {
            send(lvl, arguments);
            if (orig) orig.apply(console, arguments);
          };
        });
        window.onerror = function(msg, src, line) {
          BathalaConsole.postMessage('error|' + msg + ' (line ' + line + ')');
        };
        if (!window.BathalaBridge) {
          window.BathalaBridge = {
            showToast: function(m) { BathalaConsole.postMessage('info|[Toast] ' + m); },
            vibrate: function(ms) { BathalaConsole.postMessage('info|[Vibrate] ' + ms + 'ms'); },
            getDeviceInfo: function() { return 'Bathala IDE Live Preview'; }
          };
        }
      })();
    ''';
    try {
      await _controller.runJavaScript(js);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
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
              const Icon(Icons.phone_android, size: 16, color: ForgeTheme.crimson),
              const SizedBox(width: 8),
              const Text(
                'OFFLINE LIVE PREVIEW',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: ForgeTheme.textSecondary,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _loadProject,
                icon: const Icon(Icons.refresh, size: 18),
                tooltip: 'Reload Preview',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              ),
              const SizedBox(width: 4),
              FilledButton.icon(
                onPressed: widget.onBuildApk,
                icon: const Icon(Icons.android, size: 15),
                label: const Text('Build APK', style: TextStyle(fontSize: 12)),
                style: FilledButton.styleFrom(
                  backgroundColor: ForgeTheme.crimson,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                  minimumSize: const Size(0, 30),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _missingIndex
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.html, size: 42, color: ForgeTheme.textMuted),
                        const SizedBox(height: 10),
                        const Text(
                          'No index.html found in this project',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Create an index.html file to preview and package your app as an Android APK.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: ForgeTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              : Stack(
                  children: [
                    WebViewWidget(controller: _controller),
                    if (_loading)
                      const Center(
                        child: CircularProgressIndicator(color: ForgeTheme.crimson),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
