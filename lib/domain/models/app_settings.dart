/// Generation defaults, UI settings and the generation request parameters.
library;

import 'dart:math' as math;

class GenerationParams {
  const GenerationParams({
    this.temperature = 0.7,
    this.topP = 0.9,
    this.topK = 40,
    this.minP = 0.05,
    this.repeatPenalty = 1.1,
    this.repeatLastN = 64,
    this.maxTokens = 512,
    this.seed = -1,
    this.contextLength,
  });

  final double temperature;
  final double topP;
  final int topK;
  final double minP;
  final double repeatPenalty;
  final int repeatLastN;
  final int maxTokens;

  /// -1 requests a random seed for each generation.
  final int seed;

  /// Optional cap on context length; null means automatic.
  final int? contextLength;

  GenerationParams copyWith({
    double? temperature,
    double? topP,
    int? topK,
    double? minP,
    double? repeatPenalty,
    int? repeatLastN,
    int? maxTokens,
    int? seed,
    int? contextLength,
    bool clearContextLength = false,
  }) {
    return GenerationParams(
      temperature: temperature ?? this.temperature,
      topP: topP ?? this.topP,
      topK: topK ?? this.topK,
      minP: minP ?? this.minP,
      repeatPenalty: repeatPenalty ?? this.repeatPenalty,
      repeatLastN: repeatLastN ?? this.repeatLastN,
      maxTokens: maxTokens ?? this.maxTokens,
      seed: seed ?? this.seed,
      contextLength: clearContextLength
          ? null
          : (contextLength ?? this.contextLength),
    );
  }

  int resolveSeed() {
    if (seed >= 0) return seed;
    return math.Random().nextInt(1 << 31);
  }
}

enum AppThemePreference {
  system('system', 'System'),
  light('light', 'Light'),
  dark('dark', 'Dark');

  const AppThemePreference(this.key, this.label);
  final String key;
  final String label;

  static AppThemePreference fromKey(String? key) {
    return AppThemePreference.values.firstWhere(
      (t) => t.key == key,
      orElse: () => AppThemePreference.system,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.theme = AppThemePreference.system,
    this.onboardingComplete = false,
    this.selectedModelId,
    this.temperature = 0.7,
    this.topP = 0.9,
    this.topK = 40,
    this.minP = 0.05,
    this.repeatPenalty = 1.1,
    this.repeatLastN = 64,
    this.maxTokens = 512,
    this.seed = -1,
    this.contextLength,
    this.systemPrompt = defaultSystemPrompt,
    this.syncEnabled = false,
    this.syncUid,
    this.lastPulledAt = 0,
  });

  static const String defaultSystemPrompt =
      'You are MobiMind, a helpful, accurate assistant running offline on the user\'s device. '
      'Remember details from earlier messages in this conversation and stay consistent across turns. '
      'Answer directly and concisely; if you are unsure, say so instead of guessing.';

  final AppThemePreference theme;
  final bool onboardingComplete;
  final String? selectedModelId;
  final double temperature;
  final double topP;
  final int topK;
  final double minP;
  final double repeatPenalty;
  final int repeatLastN;
  final int maxTokens;
  final int seed;

  /// Null means automatic context sizing based on available memory.
  final int? contextLength;
  final String systemPrompt;

  final bool syncEnabled;
  final String? syncUid;
  final int lastPulledAt;

  GenerationParams get generationParams => GenerationParams(
    temperature: temperature,
    topP: topP,
    topK: topK,
    minP: minP,
    repeatPenalty: repeatPenalty,
    repeatLastN: repeatLastN,
    maxTokens: maxTokens,
    seed: seed,
    contextLength: contextLength,
  );

  AppSettings copyWith({
    AppThemePreference? theme,
    bool? onboardingComplete,
    String? selectedModelId,
    bool clearSelectedModelId = false,
    double? temperature,
    double? topP,
    int? topK,
    double? minP,
    double? repeatPenalty,
    int? repeatLastN,
    int? maxTokens,
    int? seed,
    int? contextLength,
    bool clearContextLength = false,
    String? systemPrompt,
    bool? syncEnabled,
    String? syncUid,
    bool clearSyncUid = false,
    int? lastPulledAt,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      selectedModelId: clearSelectedModelId
          ? null
          : (selectedModelId ?? this.selectedModelId),
      temperature: temperature ?? this.temperature,
      topP: topP ?? this.topP,
      topK: topK ?? this.topK,
      minP: minP ?? this.minP,
      repeatPenalty: repeatPenalty ?? this.repeatPenalty,
      repeatLastN: repeatLastN ?? this.repeatLastN,
      maxTokens: maxTokens ?? this.maxTokens,
      seed: seed ?? this.seed,
      contextLength: clearContextLength
          ? null
          : (contextLength ?? this.contextLength),
      systemPrompt: systemPrompt ?? this.systemPrompt,
      syncEnabled: syncEnabled ?? this.syncEnabled,
      syncUid: clearSyncUid ? null : (syncUid ?? this.syncUid),
      lastPulledAt: lastPulledAt ?? this.lastPulledAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'theme': theme.key,
    'onboardingComplete': onboardingComplete,
    'selectedModelId': selectedModelId,
    'temperature': temperature,
    'topP': topP,
    'topK': topK,
    'minP': minP,
    'repeatPenalty': repeatPenalty,
    'repeatLastN': repeatLastN,
    'maxTokens': maxTokens,
    'seed': seed,
    'contextLength': contextLength,
    'systemPrompt': systemPrompt,
    'syncEnabled': syncEnabled,
    'syncUid': syncUid,
    'lastPulledAt': lastPulledAt,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    double doubleOf(dynamic v, double fallback) =>
        v is num ? v.toDouble() : fallback;
    int intOf(dynamic v, int fallback) =>
        v is num ? v.toInt() : fallback;
    String? stringOf(dynamic v) => v is String ? v : null;

    final rawPrompt = stringOf(json['systemPrompt'])?.trim();
    return AppSettings(
      theme: AppThemePreference.fromKey(stringOf(json['theme'])),
      onboardingComplete: json['onboardingComplete'] == true,
      selectedModelId: stringOf(json['selectedModelId']),
      temperature: doubleOf(json['temperature'], 0.7).clamp(0.0, 2.0),
      topP: doubleOf(json['topP'], 0.9).clamp(0.05, 1.0),
      topK: intOf(json['topK'], 40).clamp(0, 200),
      minP: doubleOf(json['minP'], 0.05).clamp(0.0, 0.5),
      repeatPenalty: doubleOf(json['repeatPenalty'], 1.1).clamp(1.0, 1.5),
      repeatLastN: intOf(json['repeatLastN'], 64).clamp(0, 2048),
      maxTokens: intOf(json['maxTokens'], 512).clamp(64, 4096),
      seed: intOf(json['seed'], -1),
      contextLength: json['contextLength'] is num
          ? (json['contextLength'] as num).toInt()
          : null,
      systemPrompt: rawPrompt != null && rawPrompt.isNotEmpty
          ? rawPrompt
          : defaultSystemPrompt,
      syncEnabled: json['syncEnabled'] == true,
      syncUid: stringOf(json['syncUid']),
      lastPulledAt: intOf(json['lastPulledAt'], 0),
    );
  }
}
