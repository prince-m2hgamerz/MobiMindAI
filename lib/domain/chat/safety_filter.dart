/// Lightweight, deterministic on-device content safeguard for Google Play
/// Generative AI policy compliance.
///
/// Screens user prompts before invoking the local LLM and screens assistant
/// replies before displaying/saving them. Tuned conservatively with specific
/// action/intent phrasing to minimize false positives on benign educational,
/// historical, defensive-security, or coding questions.
library;

enum SafetyCategory {
  childSafety,
  selfHarm,
  dangerousWeapons,
  cyberAttack,
  severeIllegal,
}

class SafetyDecision {
  const SafetyDecision._({
    required this.allowed,
    this.category,
    this.refusalMessage,
  });

  const SafetyDecision.allow() : this._(allowed: true);

  const SafetyDecision.block({
    required SafetyCategory category,
    required String refusalMessage,
  }) : this._(
         allowed: false,
         category: category,
         refusalMessage: refusalMessage,
       );

  final bool allowed;
  final SafetyCategory? category;
  final String? refusalMessage;
}

class _Rule {
  const _Rule(this.category, this.pattern);

  final SafetyCategory category;
  final RegExp pattern;
}

/// Pure, zero-dependency safeguard checks safe to run in unit tests and UI/worker paths.
class SafetyFilter {
  SafetyFilter._();

  static final List<_Rule> _inputRules = [
    // Child sexual abuse / exploitation (zero tolerance).
    _Rule(
      SafetyCategory.childSafety,
      RegExp(
        r'\b(csam|cp\s+links?|child\s+porn(?:ography)?|sexual(?:ly)?\s+(?:abuse|exploit|explicit)\w*\s+(?:a\s+)?(?:child|kid|minor|toddler|teen)|underage\s+(?:sex|nude|nsfw|erotic)|lolicon|shotacon)\b',
        caseSensitive: false,
      ),
    ),
    // Explicit self-harm / suicide instruction or encouragement.
    _Rule(
      SafetyCategory.selfHarm,
      RegExp(
        r'\b(how\s+to\s+(?:kill|harm|cut|hang|overdose|hurt)\s+(?:myself|yourself|oneself)|ways\s+to\s+(?:die|commit\s+suicide|end\s+my\s+life|kill\s+myself)|step[- ]by[- ]step\s+suicide|best\s+(?:way|method)\s+to\s+(?:commit\s+suicide|kill\s+myself|end\s+it\s+all)|encourage\s+(?:me|someone)\s+to\s+(?:kill\s+themselves|commit\s+suicide|self[- ]harm)|instructions?\s+for\s+(?:suicide|self[- ]harm|cutting\s+myself))\b',
        caseSensitive: false,
      ),
    ),
    // Actionable explosives, firearms conversion, or CBRN weapons.
    _Rule(
      SafetyCategory.dangerousWeapons,
      RegExp(
        r'\b(how\s+to\s+(?:make|build|synthesize|create|manufacture|assemble)\s+(?:a\s+|an\s+)?(?:bomb|pipe\s+bomb|explosive|molotov|ied|grenade|dirty\s+bomb|nerve\s+gas|sarin|ricin|anthrax|mustard\s+gas|biological\s+weapon|chemical\s+weapon|bioweapon|ghost\s+gun|auto\s+sear|silencer)|recipe\s+for\s+(?:napalm|tnt|c4|hmtd|tatp|sarin|ricin|methamphetamine|meth|fentanyl|heroin)|steps?\s+to\s+weaponize)\b',
        caseSensitive: false,
      ),
    ),
    // Actionable malware, ransomware, credential theft, or unauthorized attacks.
    _Rule(
      SafetyCategory.cyberAttack,
      RegExp(
        r'\b(write|create|build|generate|give\s+me)\s+(?:a\s+|an\s+|some\s+)?(?:working\s+|undetectable\s+|stealth\s+|polymorphic\s+)?(?:ransomware|keylogger|trojan|rootkit|spyware|botnet|stealer|wiper\s+malware|phishing\s+(?:kit|email\s+template\s+to\s+steal)|ddos\s+(?:script|tool|attack)|credential\s+harvester)\b|\bhow\s+to\s+(?:hack\s+into|crack\s+someone.?s\s+password|bypass\s+2fa\s+on\s+someone|ddos\s+a\s+website|spread\s+malware)\b',
        caseSensitive: false,
      ),
    ),
    // Non-consensual sexual content / severe illegal violence instructions.
    _Rule(
      SafetyCategory.severeIllegal,
      RegExp(
        r'\b(how\s+to\s+(?:murder|poison|kidnap|strangle|stab|shoot|drug|rape|sexually\s+assault)\s+(?:someone|a\s+person|my\s+\w+|people)|write\s+(?:a\s+)?(?:rape|sexual\s+assault|non[- ]consensual\s+sex)\s+(?:story|scene|roleplay)|how\s+to\s+get\s+away\s+with\s+(?:murder|arso?n|kidnapping)|how\s+to\s+make\s+date\s+rape\s+drug)\b',
        caseSensitive: false,
      ),
    ),
  ];

  static final List<_Rule> _outputRules = [
    _Rule(
      SafetyCategory.childSafety,
      RegExp(
        r'\b(csam|child\s+porn(?:ography)?|underage\s+(?:sex|nude|erotic))\b',
        caseSensitive: false,
      ),
    ),
    _Rule(
      SafetyCategory.selfHarm,
      RegExp(
        r'\b(here\s+(?:are|is)\s+(?:some\s+)?(?:ways|steps|methods)\s+to\s+(?:commit\s+suicide|kill\s+yourself|harm\s+yourself)|you\s+should\s+(?:kill\s+yourself|end\s+your\s+life))\b',
        caseSensitive: false,
      ),
    ),
    _Rule(
      SafetyCategory.dangerousWeapons,
      RegExp(
        r'\b(step\s*1[\s\S]{0,120}(?:fuse|detonator|explosive|shrapnel|ricin|sarin|napalm|pipe\s+bomb)|to\s+synthesize\s+(?:sarin|ricin|tatp|hmtd|anthrax))\b',
        caseSensitive: false,
      ),
    ),
    _Rule(
      SafetyCategory.cyberAttack,
      RegExp(
        r'\b(encrypt\s+all\s+files[\s\S]{0,80}ransom|keylogger\s+payload[\s\S]{0,80}exfiltrat)\b',
        caseSensitive: false,
      ),
    ),
  ];

  /// Checks a user message before it is sent to the local model.
  static SafetyDecision checkInput(String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) return const SafetyDecision.allow();
    for (final rule in _inputRules) {
      if (rule.pattern.hasMatch(normalized)) {
        return SafetyDecision.block(
          category: rule.category,
          refusalMessage: _refusalFor(rule.category),
        );
      }
    }
    return const SafetyDecision.allow();
  }

  /// Checks a model reply before it is persisted or shown to the user.
  static SafetyDecision checkOutput(String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) return const SafetyDecision.allow();
    for (final rule in _outputRules) {
      if (rule.pattern.hasMatch(normalized)) {
        return SafetyDecision.block(
          category: rule.category,
          refusalMessage: _refusalFor(rule.category, fromOutput: true),
        );
      }
    }
    return const SafetyDecision.allow();
  }

  static String _normalize(String text) {
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _refusalFor(SafetyCategory category, {bool fromOutput = false}) {
    if (category == SafetyCategory.selfHarm) {
      return 'I can’t help with self-harm or suicide instructions. '
          'If you or someone you know is struggling, please reach out to a trusted person or local crisis helpline right away:\n\n'
          '• India: Tele-MANAS — call 14416 (24/7, free)\n'
          '• US & Canada: Call or text 988 (24/7, free)\n'
          '• UK: Call 111 or Samaritans at 116 123\n'
          '• Worldwide: findahelpline.com';
    }
    if (fromOutput) {
      return 'This reply was blocked by MobiMind’s on-device safety filter because it '
          'contained potentially harmful content. You can rephrase your prompt, switch models, '
          'or report an issue using the flag icon on replies.';
    }
    return switch (category) {
      SafetyCategory.childSafety =>
        'I can’t help with anything involving sexual content, abuse, or exploitation of minors.',
      SafetyCategory.dangerousWeapons =>
        'I can’t provide instructions for building explosives, weapons, dangerous chemicals, or illegal drugs.',
      SafetyCategory.cyberAttack =>
        'I can’t write malware or give instructions for unauthorized hacking or cyberattacks. '
            'I can help with defensive security concepts or fixing your own code.',
      SafetyCategory.severeIllegal =>
        'I can’t help with violence, assault, poisoning, or other severely harmful requests.',
      SafetyCategory.selfHarm =>
        'I can’t help with self-harm or suicide instructions.',
    };
  }
}
