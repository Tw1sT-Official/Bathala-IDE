import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/project_models.dart';

class ProjectService {
  static const List<ProjectTemplate> templates = [
    ProjectTemplate(
      id: 'starter_counter',
      title: 'Starter Interactive App',
      subtitle: 'Dark modern UI with Android Toast & Vibration bridge demo',
      badge: 'BEGINNER',
      files: {
        'index.html': '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no" />
  <title>My Bathala App</title>
  <link rel="stylesheet" href="style.css" />
</head>
<body>
  <main class="shell">
    <span class="pill">BUILT WITH BATHALA IDE</span>
    <h1>Tap Counter</h1>
    <p class="sub">100% Offline Pocket Android App</p>

    <div class="counter-card">
      <div id="count" class="count">0</div>
      <div class="btn-row">
        <button id="decBtn" class="btn ghost">-1</button>
        <button id="incBtn" class="btn primary">+1 Tap</button>
      </div>
      <button id="resetBtn" class="btn subtle">Reset Counter</button>
    </div>

    <button id="toastBtn" class="btn outline">Test Native Android Bridge</button>
  </main>
  <script src="app.js"></script>
</body>
</html>
''',
        'style.css': '''* { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, -apple-system, sans-serif; }
body {
  min-height: 100vh;
  background: radial-gradient(circle at top, #1b1220 0%, #0a0a0e 65%);
  color: #f3f4f8;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24px;
}
.shell { width: 100%; max-width: 380px; text-align: center; }
.pill {
  display: inline-block;
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 1.4px;
  color: #ff1a2e;
  border: 1px solid rgba(255, 26, 46, 0.45);
  background: rgba(255, 26, 46, 0.12);
  padding: 6px 12px;
  border-radius: 999px;
  margin-bottom: 14px;
}
h1 { font-size: 30px; margin-bottom: 6px; }
.sub { color: #9ea3b8; font-size: 14px; margin-bottom: 24px; }
.counter-card {
  background: #14141f;
  border: 1px solid #262636;
  border-radius: 20px;
  padding: 28px 20px;
  margin-bottom: 16px;
}
.count { font-size: 64px; font-weight: 800; color: #ff1a2e; margin-bottom: 20px; }
.btn-row { display: flex; gap: 12px; margin-bottom: 12px; }
.btn {
  width: 100%;
  border: none;
  border-radius: 12px;
  padding: 14px;
  font-size: 15px;
  font-weight: 700;
  cursor: pointer;
  transition: transform 0.1s ease;
}
.btn:active { transform: scale(0.96); }
.primary { background: #ff1a2e; color: #fff; }
.ghost { background: #202030; color: #f3f4f8; }
.subtle { background: transparent; color: #9ea3b8; padding: 10px; }
.outline { background: transparent; color: #f3f4f8; border: 1px solid #2f2f45; }
''',
        'app.js': '''let count = Number(localStorage.getItem('bathala_count') || 0);
const countEl = document.getElementById('count');

function render() {
  countEl.textContent = count;
  localStorage.setItem('bathala_count', String(count));
}

document.getElementById('incBtn').addEventListener('click', () => {
  count++;
  render();
  if (window.BathalaBridge) BathalaBridge.vibrate(25);
  console.log('Count increased to', count);
});

document.getElementById('decBtn').addEventListener('click', () => {
  count--;
  render();
  if (window.BathalaBridge) BathalaBridge.vibrate(15);
});

document.getElementById('resetBtn').addEventListener('click', () => {
  count = 0;
  render();
  console.log('Counter reset');
});

document.getElementById('toastBtn').addEventListener('click', () => {
  if (window.BathalaBridge) {
    BathalaBridge.showToast('Hello from ' + BathalaBridge.getDeviceInfo());
    BathalaBridge.vibrate(40);
  } else {
    alert('BathalaBridge works natively when installed as an APK!');
  }
});

render();
''',
      },
    ),
    ProjectTemplate(
      id: 'neon_arcade',
      title: 'Neon Dodge Arcade Game',
      subtitle: '60fps touch HTML5 Canvas game ready to compile into an APK',
      badge: 'GAME',
      files: {
        'index.html': '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no" />
  <title>Neon Dodge</title>
  <link rel="stylesheet" href="style.css" />
</head>
<body>
  <div class="hud">
    <span>SCORE: <b id="score">0</b></span>
    <span>BEST: <b id="best">0</b></span>
  </div>
  <canvas id="game"></canvas>
  <div id="overlay" class="overlay">
    <h2>NEON DODGE</h2>
    <p>Drag anywhere to dodge incoming crimson blocks</p>
    <button id="startBtn">PLAY</button>
  </div>
  <script src="game.js"></script>
</body>
</html>
''',
        'style.css': '''* { margin: 0; padding: 0; box-sizing: border-box; user-select: none; }
body { background: #09090d; color: #fff; overflow: hidden; font-family: system-ui, sans-serif; }
canvas { display: block; width: 100vw; height: 100vh; touch-action: none; }
.hud {
  position: fixed; top: 16px; left: 16px; right: 16px;
  display: flex; justify-content: space-between;
  font-size: 14px; letter-spacing: 1px; z-index: 5; pointer-events: none;
}
.hud b { color: #ff1a2e; }
.overlay {
  position: fixed; inset: 0; background: rgba(10,10,14,0.85);
  display: flex; flex-direction: column; align-items: center; justify-content: center;
  gap: 14px; text-align: center; padding: 24px; z-index: 10;
}
.overlay.hidden { display: none; }
.overlay h2 { font-size: 32px; letter-spacing: 3px; color: #ff1a2e; }
.overlay p { color: #9ea3b8; font-size: 14px; }
.overlay button {
  background: #ff1a2e; color: #fff; border: none; border-radius: 12px;
  padding: 14px 36px; font-weight: 800; font-size: 16px; letter-spacing: 1.5px;
}
''',
        'game.js': '''const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
const scoreEl = document.getElementById('score');
const bestEl = document.getElementById('best');
const overlay = document.getElementById('overlay');

let w = 0, h = 0, running = false, score = 0;
let best = Number(localStorage.getItem('neon_best') || 0);
bestEl.textContent = best;

const player = { x: 0, y: 0, r: 16 };
let blocks = [];

function resize() {
  w = canvas.width = window.innerWidth;
  h = canvas.height = window.innerHeight;
  player.x = w / 2;
  player.y = h - 100;
}
window.addEventListener('resize', resize);
resize();

function movePlayer(clientX) {
  player.x = Math.max(player.r, Math.min(w - player.r, clientX));
}
canvas.addEventListener('touchmove', (e) => movePlayer(e.touches[0].clientX));
canvas.addEventListener('mousemove', (e) => { if (running) movePlayer(e.clientX); });

function start() {
  running = true;
  score = 0;
  blocks = [];
  player.x = w / 2;
  overlay.classList.add('hidden');
  loop();
}
document.getElementById('startBtn').addEventListener('click', start);

function loop() {
  if (!running) return;
  ctx.fillStyle = 'rgba(9, 9, 13, 0.35)';
  ctx.fillRect(0, 0, w, h);

  if (Math.random() < 0.06) {
    const size = 24 + Math.random() * 28;
    blocks.push({ x: Math.random() * (w - size), y: -size, s: size, v: 4 + score * 0.015 });
  }

  ctx.fillStyle = '#38bdf8';
  ctx.beginPath();
  ctx.arc(player.x, player.y, player.r, 0, Math.PI * 2);
  ctx.fill();

  ctx.fillStyle = '#ff1a2e';
  for (let i = blocks.length - 1; i >= 0; i--) {
    const b = blocks[i];
    b.y += b.v;
    ctx.fillRect(b.x, b.y, b.s, b.s);

    if (
      player.x + player.r > b.x &&
      player.x - player.r < b.x + b.s &&
      player.y + player.r > b.y &&
      player.y - player.r < b.y + b.s
    ) {
      running = false;
      if (window.BathalaBridge) BathalaBridge.vibrate(100);
      if (score > best) {
        best = score;
        localStorage.setItem('neon_best', String(best));
        bestEl.textContent = best;
      }
      overlay.classList.remove('hidden');
      return;
    }

    if (b.y > h) {
      blocks.splice(i, 1);
      score++;
      scoreEl.textContent = score;
    }
  }
  requestAnimationFrame(loop);
}
''',
      },
    ),
    ProjectTemplate(
      id: 'pocket_notes',
      title: 'Offline Notes & Checklist',
      subtitle: 'Local storage notes app with instant add & delete',
      badge: 'UTILITY',
      files: {
        'index.html': '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Pocket Notes</title>
  <link rel="stylesheet" href="style.css" />
</head>
<body>
  <header>
    <h1>Pocket Notes</h1>
    <p>Saved offline on your device</p>
  </header>
  <form id="noteForm">
    <input id="noteInput" type="text" placeholder="Write a quick note..." required />
    <button type="submit">Add</button>
  </form>
  <ul id="list"></ul>
  <script src="app.js"></script>
</body>
</html>
''',
        'style.css': '''* { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, sans-serif; }
body { background: #0a0a0e; color: #f3f4f8; padding: 22px; min-height: 100vh; }
header { margin-bottom: 18px; }
h1 { color: #ff1a2e; font-size: 26px; }
header p { color: #9ea3b8; font-size: 13px; margin-top: 4px; }
form { display: flex; gap: 10px; margin-bottom: 18px; }
input {
  flex: 1; background: #14141f; border: 1px solid #262636;
  border-radius: 12px; padding: 12px 14px; color: #fff; font-size: 15px;
}
button {
  background: #ff1a2e; color: #fff; border: none;
  border-radius: 12px; padding: 0 18px; font-weight: 700;
}
ul { list-style: none; display: flex; flex-direction: column; gap: 10px; }
li {
  background: #14141f; border: 1px solid #262636; border-radius: 12px;
  padding: 14px; display: flex; justify-content: space-between; align-items: center;
}
li button { background: #262636; padding: 6px 10px; font-size: 12px; }
''',
        'app.js': r'''let notes = JSON.parse(localStorage.getItem('pocket_notes') || '["Try editing this app in Bathala IDE!"]');
const list = document.getElementById('list');
const input = document.getElementById('noteInput');

function saveAndRender() {
  localStorage.setItem('pocket_notes', JSON.stringify(notes));
  list.innerHTML = '';
  notes.forEach((text, i) => {
    const li = document.createElement('li');
    li.innerHTML = `<span>${text}</span><button onclick="removeNote(${i})">Delete</button>`;
    list.appendChild(li);
  });
}

window.removeNote = (i) => {
  notes.splice(i, 1);
  saveAndRender();
};

document.getElementById('noteForm').addEventListener('submit', (e) => {
  e.preventDefault();
  const val = input.value.trim();
  if (!val) return;
  notes.unshift(val);
  input.value = '';
  saveAndRender();
});

saveAndRender();
''',
      },
    ),
    ProjectTemplate(
      id: 'blank_app',
      title: 'Blank Android App',
      subtitle: 'Clean HTML, CSS, and JS canvas to build anything from scratch',
      badge: 'CLEAN',
      files: {
        'index.html': '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>New App</title>
  <link rel="stylesheet" href="style.css" />
</head>
<body>
  <h1>Hello, Bathala IDE!</h1>
  <p>Edit index.html, style.css, or app.js — then tap Run or Build APK.</p>
  <script src="app.js"></script>
</body>
</html>
''',
        'style.css': '''body {
  background: #0a0a0e;
  color: #f3f4f8;
  font-family: system-ui, sans-serif;
  padding: 32px;
}
h1 { color: #ff1a2e; margin-bottom: 8px; }
''',
        'app.js': '''console.log('App loaded cleanly!');
''',
      },
    ),
  ];

  Future<Directory> _projectsRoot() async {
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory('${docs.path}${Platform.pathSeparator}BathalaProjects');
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    return root;
  }

  Future<List<ForgeProject>> listProjects() async {
    final root = await _projectsRoot();
    final projects = <ForgeProject>[];
    await for (final entity in root.list()) {
      if (entity is Directory) {
        final metaFile = File('${entity.path}${Platform.pathSeparator}bathala.json');
        if (await metaFile.exists()) {
          try {
            final map = jsonDecode(await metaFile.readAsString()) as Map<String, dynamic>;
            projects.add(ForgeProject.fromJson(map, entity.path));
          } catch (_) {}
        }
      }
    }
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  Future<ForgeProject> createProject({
    required String name,
    required String packageName,
    required ProjectTemplate template,
  }) async {
    final root = await _projectsRoot();
    final id = 'proj_${DateTime.now().millisecondsSinceEpoch}';
    final dir = Directory('${root.path}${Platform.pathSeparator}$id');
    await dir.create(recursive: true);

    final project = ForgeProject(
      id: id,
      name: name.trim().isEmpty ? 'My Bathala App' : name.trim(),
      packageName: packageName.trim().isEmpty
          ? _defaultPackage(name)
          : packageName.trim().toLowerCase(),
      templateId: template.id,
      directoryPath: dir.path,
      updatedAt: DateTime.now(),
    );

    await File('${dir.path}${Platform.pathSeparator}bathala.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(project.toJson()));

    for (final entry in template.files.entries) {
      final file = File('${dir.path}${Platform.pathSeparator}${entry.key}');
      await file.parent.create(recursive: true);
      await file.writeAsString(entry.value);
    }

    return project;
  }

  Future<void> updateProjectMeta(ForgeProject project) async {
    final meta = File('${project.directoryPath}${Platform.pathSeparator}bathala.json');
    await meta.writeAsString(
      const JsonEncoder.withIndent('  ').convert(project.toJson()),
    );
  }

  Future<void> deleteProject(ForgeProject project) async {
    final dir = Directory(project.directoryPath);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  Future<List<String>> listProjectFiles(ForgeProject project) async {
    final dir = Directory(project.directoryPath);
    if (!await dir.exists()) return [];
    final files = <String>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        final rel = entity.path
            .substring(dir.path.length + 1)
            .replaceAll('\\', '/');
        if (rel != 'bathala.json' && !rel.startsWith('.')) {
          files.add(rel);
        }
      }
    }
    files.sort((a, b) {
      if (a == 'index.html') return -1;
      if (b == 'index.html') return 1;
      return a.compareTo(b);
    });
    return files;
  }

  Future<String> readFile(ForgeProject project, String relativePath) async {
    final file = File('${project.directoryPath}${Platform.pathSeparator}$relativePath');
    if (!await file.exists()) return '';
    return file.readAsString();
  }

  Future<void> writeFile(
    ForgeProject project,
    String relativePath,
    String content,
  ) async {
    final file = File('${project.directoryPath}${Platform.pathSeparator}$relativePath');
    await file.parent.create(recursive: true);
    await file.writeAsString(content);
  }

  Future<void> deleteFile(ForgeProject project, String relativePath) async {
    final file = File('${project.directoryPath}${Platform.pathSeparator}$relativePath');
    if (await file.exists()) {
      await file.delete();
    }
  }

  static String _defaultPackage(String name) {
    final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final clean = slug.isEmpty ? 'myapp' : (RegExp(r'^[0-9]').hasMatch(slug) ? 'a$slug' : slug);
    return 'com.bathalaide.$clean';
  }
}
