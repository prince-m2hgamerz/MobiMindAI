/// Helpers for parsing and stripping reasoning (`<think>...</think>`) blocks
/// emitted by hybrid thinking models such as Qwen3 and SmolLM3.
///
/// Handles:
/// - Complete blocks (`<think>reasoning</think>answer`)
/// - Empty / whitespace-only blocks (`<think> </think>`, `<think>\n\n</think>`)
/// - Multiple blocks in a single reply
/// - Unclosed blocks while streaming or after hitting `maxTokens`
/// - Trailing partial tag prefixes during token-by-token streaming (e.g. `<thi`)
///   so raw XML tag fragments never flash in the chat UI.
/// - Alternate tag styles (`<thought>...</thought>`, `<|think|>...<|/think|>`)
library;

/// Families in the verified catalog that use `<think>...</think>` reasoning.
const Set<String> kThinkingModelFamilies = {'qwen3', 'smollm3'};

/// Returns true when [family] is a hybrid thinking model family.
bool isThinkingModelFamily(String family) =>
    kThinkingModelFamilies.contains(family.trim().toLowerCase());

/// Structured view of a model reply split into visible answer and reasoning.
class ThinkingParseResult {
  const ThinkingParseResult({
    required this.answer,
    required this.thinking,
    required this.isInsideThinking,
    required this.sawThinkTag,
  });

  /// User-facing response with all reasoning tags removed.
  final String answer;

  /// Extracted reasoning text (trimmed), or empty string if none was emitted.
  final String thinking;

  /// True while the parser is inside an unclosed `<think>` / `<thought>` tag.
  final bool isInsideThinking;

  /// True when any thinking tag appeared in the raw text (even if empty).
  final bool sawThinkTag;

  bool get hasAnswer => answer.trim().isNotEmpty;
  bool get hasThinking => thinking.trim().isNotEmpty;
  bool get isOnlyEmptyThink => sawThinkTag && !hasAnswer && !hasThinking;
}

const List<({String open, String close})> _tagPairs = [
  (open: '<think>', close: '</think>'),
  (open: '<thought>', close: '</thought>'),
  (open: '<|think|>', close: '<|/think|>'),
];

/// Parses [raw] into visible answer and reasoning text.
///
/// Set [isComplete] to false during live streaming so trailing partial tag
/// prefixes (like `<th`) are temporarily held back rather than shown briefly.
ThinkingParseResult parseThinkingResponse(
  String raw, {
  bool isComplete = false,
}) {
  if (raw.isEmpty) {
    return const ThinkingParseResult(
      answer: '',
      thinking: '',
      isInsideThinking: false,
      sawThinkTag: false,
    );
  }

  final lower = raw.toLowerCase();
  final answerBuf = StringBuffer();
  final thinkBuf = StringBuffer();
  var cursor = 0;
  var inThink = false;
  var sawTag = false;
  ({String open, String close})? activePair;

  while (cursor < raw.length) {
    if (!inThink) {
      // Find the earliest opening tag from cursor onward.
      var bestIdx = -1;
      ({String open, String close})? bestPair;
      for (final pair in _tagPairs) {
        final idx = lower.indexOf(pair.open, cursor);
        if (idx != -1 && (bestIdx == -1 || idx < bestIdx)) {
          bestIdx = idx;
          bestPair = pair;
        }
      }

      if (bestIdx == -1) {
        // Check for a stray closing tag with no matching opening tag
        // (some quantized models occasionally emit `</think>` on its own).
        var strayIdx = -1;
        String? strayClose;
        for (final pair in _tagPairs) {
          final idx = lower.indexOf(pair.close, cursor);
          if (idx != -1 && (strayIdx == -1 || idx < strayIdx)) {
            strayIdx = idx;
            strayClose = pair.close;
          }
        }
        if (strayIdx != -1 && strayClose != null) {
          sawTag = true;
          answerBuf.write(raw.substring(cursor, strayIdx));
          cursor = strayIdx + strayClose.length;
          continue;
        }

        // During streaming, hold back a trailing partial opening/closing tag.
        final tail = raw.substring(cursor);
        final holdLen = isComplete ? 0 : _partialTagSuffixLength(tail);
        if (holdLen > 0) {
          answerBuf.write(tail.substring(0, tail.length - holdLen));
        } else {
          answerBuf.write(tail);
        }
        break;
      }

      answerBuf.write(raw.substring(cursor, bestIdx));
      cursor = bestIdx + bestPair!.open.length;
      inThink = true;
      sawTag = true;
      activePair = bestPair;
    } else {
      final closeTag = activePair!.close;
      final closeIdx = lower.indexOf(closeTag, cursor);
      if (closeIdx == -1) {
        final tail = raw.substring(cursor);
        final holdLen = isComplete ? 0 : _partialTagSuffixLength(tail);
        if (holdLen > 0) {
          thinkBuf.write(tail.substring(0, tail.length - holdLen));
        } else {
          thinkBuf.write(tail);
        }
        break;
      }

      final segment = raw.substring(cursor, closeIdx).trim();
      if (segment.isNotEmpty) {
        if (thinkBuf.isNotEmpty) thinkBuf.write('\n\n');
        thinkBuf.write(segment);
      }
      cursor = closeIdx + closeTag.length;
      inThink = false;
      activePair = null;
    }
  }

  final rawAnswer = answerBuf.toString();
  final cleanAnswer = sawTag
      ? rawAnswer.replaceFirst(RegExp(r'^\s+'), '')
      : (!isComplete && rawAnswer.trim().isEmpty ? '' : rawAnswer);
  final finalAnswer = isComplete ? cleanAnswer.trim() : cleanAnswer;

  return ThinkingParseResult(
    answer: finalAnswer,
    thinking: thinkBuf.toString().trim(),
    isInsideThinking: inThink,
    sawThinkTag: sawTag,
  );
}

/// Removes all `<think>...</think>`, `<thought>...</thought>`, and
/// `<|think|>...<|/think|>` blocks (including empty or unclosed ones) and
/// returns the cleaned user-facing text.
String stripThinkingBlocks(String text) {
  if (text.isEmpty) return '';
  return parseThinkingResponse(text, isComplete: true).answer;
}

/// Returns true when [text] contains thinking tags and nothing useful outside.
bool isOnlyEmptyThinkTags(String text) {
  if (text.isEmpty) return false;
  return parseThinkingResponse(text, isComplete: true).isOnlyEmptyThink;
}

int _partialTagSuffixLength(String tail) {
  final lowerTail = tail.toLowerCase();
  final maxCheck = tail.length < 12 ? tail.length : 12;
  for (var len = maxCheck; len >= 1; len--) {
    final suffix = lowerTail.substring(lowerTail.length - len);
    if (!suffix.startsWith('<')) continue;
    for (final pair in _tagPairs) {
      if ((pair.open.startsWith(suffix) && suffix.length < pair.open.length) ||
          (pair.close.startsWith(suffix) &&
              suffix.length < pair.close.length)) {
        return len;
      }
    }
  }
  return 0;
}
