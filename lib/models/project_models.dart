class ForgeProject {
  final String id;
  final String name;
  final String packageName;
  final String templateId;
  final String directoryPath;
  final DateTime updatedAt;

  const ForgeProject({
    required this.id,
    required this.name,
    required this.packageName,
    required this.templateId,
    required this.directoryPath,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'packageName': packageName,
        'templateId': templateId,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ForgeProject.fromJson(Map<String, dynamic> json, String dirPath) {
    return ForgeProject(
      id: json['id'] as String? ?? 'proj',
      name: json['name'] as String? ?? 'Untitled App',
      packageName: json['packageName'] as String? ?? 'com.bathalaide.untitled',
      templateId: json['templateId'] as String? ?? 'blank',
      directoryPath: dirPath,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  ForgeProject copyWith({
    String? name,
    String? packageName,
    DateTime? updatedAt,
  }) {
    return ForgeProject(
      id: id,
      name: name ?? this.name,
      packageName: packageName ?? this.packageName,
      templateId: templateId,
      directoryPath: directoryPath,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ProjectTemplate {
  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final Map<String, String> files;

  const ProjectTemplate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.files,
  });
}

class ConsoleEntry {
  final String level; // info, log, warn, error, build, success
  final String message;
  final DateTime timestamp;

  ConsoleEntry({
    required this.level,
    required this.message,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class BuildOutput {
  final String apkPath;
  final String? downloadsPath;
  final int sizeBytes;
  final int durationMs;
  final String packageName;
  final String appName;
  final int fileCount;
  final List<String> logs;

  const BuildOutput({
    required this.apkPath,
    required this.downloadsPath,
    required this.sizeBytes,
    required this.durationMs,
    required this.packageName,
    required this.appName,
    required this.fileCount,
    required this.logs,
  });

  factory BuildOutput.fromMap(Map<dynamic, dynamic> map) {
    return BuildOutput(
      apkPath: map['apkPath'] as String? ?? '',
      downloadsPath: map['downloadsPath'] as String?,
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      fileCount: (map['fileCount'] as num?)?.toInt() ?? 0,
      logs: (map['logs'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

enum AiProviderType {
  gemini,
  groq,
  openrouter,
  custom,
}

class AiProviderConfig {
  final AiProviderType provider;
  final String apiKey;
  final String model;
  final String customEndpoint;

  const AiProviderConfig({
    required this.provider,
    required this.apiKey,
    required this.model,
    this.customEndpoint = '',
  });

  String get displayName {
    switch (provider) {
      case AiProviderType.gemini:
        return 'Google Gemini (Free)';
      case AiProviderType.groq:
        return 'Groq (Free & Fast)';
      case AiProviderType.openrouter:
        return 'OpenRouter (Free Tier)';
      case AiProviderType.custom:
        return 'Custom OpenAI Endpoint';
    }
  }

  static String defaultModelFor(AiProviderType type) {
    switch (type) {
      case AiProviderType.gemini:
        return 'gemini-2.5-flash';
      case AiProviderType.groq:
        return 'llama-3.3-70b-versatile';
      case AiProviderType.openrouter:
        return 'meta-llama/llama-3.3-70b-instruct:free';
      case AiProviderType.custom:
        return 'qwen2.5-coder:7b';
    }
  }
}

class AiCodeSuggestion {
  final String language;
  final String? targetFile;
  final String code;

  const AiCodeSuggestion({
    required this.language,
    required this.targetFile,
    required this.code,
  });
}

class AiMessage {
  final bool isUser;
  final String text;
  final List<AiCodeSuggestion> suggestions;
  final DateTime timestamp;

  AiMessage({
    required this.isUser,
    required this.text,
    this.suggestions = const [],
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}
