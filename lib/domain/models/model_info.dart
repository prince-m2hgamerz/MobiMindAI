/// Model catalog domain models parsed from the verified bundled catalog.
library;

enum ModelCategory {
  ultraLightweight('ultraLightweight', 'Ultra Lightweight', '135M – 500M'),
  lightweight('lightweight', 'Lightweight', '500M – 1.5B'),
  balanced('balanced', 'Balanced', '1.5B – 3B'),
  advanced('advanced', 'Advanced', '3B – 4B+');

  const ModelCategory(this.jsonKey, this.label, this.parameterRange);

  final String jsonKey;
  final String label;
  final String parameterRange;

  static ModelCategory fromJson(String? value) {
    return ModelCategory.values.firstWhere(
      (c) => c.jsonKey == value,
      orElse: () => ModelCategory.lightweight,
    );
  }
}

/// Only HTTPS URLs on the allowlisted Hugging Face host are accepted.
bool isAllowedHuggingFaceUrl(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host == 'huggingface.co' &&
      !uri.hasPort &&
      uri.userInfo.isEmpty;
}

/// Download URLs must point at the allowlisted Hugging Face host.
bool isAllowedCatalogDownloadUrl(String url) {
  return url.startsWith('https://huggingface.co/') &&
      isAllowedHuggingFaceUrl(url);
}

/// Repo links fall back to the deterministic Hugging Face URL when missing or
/// when the catalog contains an unexpected scheme/host.
String safeRepoUrlFor(dynamic raw, String repoId) {
  final fallback = 'https://huggingface.co/$repoId';
  final value = raw is String ? raw : '';
  return isAllowedHuggingFaceUrl(value) ? value : fallback;
}

/// A single downloadable GGUF quantization verified against Hugging Face.
class ModelInfo {
  const ModelInfo({
    required this.id,
    required this.name,
    required this.family,
    required this.developer,
    required this.parameters,
    required this.parameterLabel,
    required this.quantization,
    required this.category,
    required this.repoId,
    required this.fileName,
    required this.downloadSizeBytes,
    required this.sha256,
    required this.contextLength,
    required this.architecture,
    required this.kvBytesPerToken,
    required this.languages,
    required this.capabilities,
    required this.license,
    required this.licenseName,
    required this.licenseUrl,
    required this.repoUrl,
    required this.description,
    required this.verifiedAt,
  });

  final String id;
  final String name;
  final String family;
  final String developer;
  final int parameters;
  final String parameterLabel;
  final String quantization;
  final ModelCategory category;
  final String repoId;
  final String fileName;
  final int downloadSizeBytes;
  final String sha256;
  final int contextLength;
  final String architecture;
  final int kvBytesPerToken;
  final List<String> languages;
  final List<String> capabilities;
  final String license;
  final String licenseName;
  final String licenseUrl;
  final String repoUrl;
  final String description;
  final String verifiedAt;

  /// Download URL derived from allowlisted catalog fields only.
  String get downloadUrl {
    final encoded = fileName.split('/').map(Uri.encodeComponent).join('/');
    return 'https://huggingface.co/$repoId/resolve/main/$encoded';
  }

  String get displayName => '$name · $quantization';

  String get licenseSummary => '$licenseName ($license)';

  bool get isSafeCatalogUrl => isAllowedCatalogDownloadUrl(downloadUrl);

  factory ModelInfo.fromJson(Map<String, dynamic> json) {
    List<String> stringList(dynamic v) =>
        (v as List<dynamic>? ?? const []).map((e) => e.toString()).toList();
    final repoId = json['repoId'] as String;

    return ModelInfo(
      id: json['id'] as String,
      name: json['name'] as String,
      family: json['family'] as String,
      developer: json['developer'] as String? ?? 'Unknown',
      parameters: (json['parameters'] as num?)?.toInt() ?? 0,
      parameterLabel: json['parameterLabel'] as String? ?? '',
      quantization: json['quantization'] as String,
      category: ModelCategory.fromJson(json['category'] as String?),
      repoId: repoId,
      fileName: json['fileName'] as String,
      downloadSizeBytes: (json['downloadSizeBytes'] as num).toInt(),
      sha256: (json['sha256'] as String).toLowerCase(),
      contextLength: (json['contextLength'] as num).toInt(),
      architecture: json['architecture'] as String? ?? 'unknown',
      kvBytesPerToken: (json['kvBytesPerToken'] as num).toInt(),
      languages: stringList(json['languages']),
      capabilities: stringList(json['capabilities']),
      license: json['license'] as String? ?? 'unknown',
      licenseName: json['licenseName'] as String? ?? 'Unknown license',
      licenseUrl: json['licenseUrl'] as String? ?? '',
      repoUrl: safeRepoUrlFor(json['repoUrl'], repoId),
      description: json['description'] as String? ?? '',
      verifiedAt: json['verifiedAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'family': family,
    'developer': developer,
    'parameters': parameters,
    'parameterLabel': parameterLabel,
    'quantization': quantization,
    'category': category.jsonKey,
    'repoId': repoId,
    'fileName': fileName,
    'downloadSizeBytes': downloadSizeBytes,
    'sha256': sha256,
    'contextLength': contextLength,
    'architecture': architecture,
    'kvBytesPerToken': kvBytesPerToken,
    'languages': languages,
    'capabilities': capabilities,
    'license': license,
    'licenseName': licenseName,
    'licenseUrl': licenseUrl,
    'repoUrl': repoUrl,
    'description': description,
    'verifiedAt': verifiedAt,
  };
}

/// The bundled catalog document.
class ModelCatalog {
  const ModelCatalog({
    required this.schemaVersion,
    required this.generatedAt,
    required this.source,
    required this.models,
  });

  final int schemaVersion;
  final String generatedAt;
  final String source;
  final List<ModelInfo> models;

  factory ModelCatalog.fromJson(Map<String, dynamic> json) {
    final models = (json['models'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ModelInfo.fromJson)
        .where((m) => m.isSafeCatalogUrl && m.sha256.length == 64)
        .toList(growable: false);
    return ModelCatalog(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      generatedAt: json['generatedAt'] as String? ?? '',
      source: json['source'] as String? ?? '',
      models: models,
    );
  }
}
