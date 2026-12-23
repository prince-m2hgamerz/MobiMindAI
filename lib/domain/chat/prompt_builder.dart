/// Pure prompt construction and context-trimming helpers shared by the chat
/// controller and the inference worker isolate.
library;

import '../models/chat_models.dart';
import 'thinking_parser.dart';

/// Builds a chat-template friendly message list from stored history.
///
/// - Drops error/empty messages and system rows (the system prompt is supplied
///   separately from settings).
/// - Skips leading assistant messages that lost their user turn.
/// - Merges consecutive messages with the same role, because several chat
///   templates (Gemma, Llama) require strict user/assistant alternation.
List<Map<String, String>> buildChatPrompt({
  required String systemPrompt,
  required Iterable<ChatMessage> history,
}) {
  final result = <Map<String, String>>[];
  final system = systemPrompt.trim();
  if (system.isNotEmpty) {
    result.add({'role': 'system', 'content': system});
  }

  void append(String role, String content) {
    final text = content.trim();
    if (text.isEmpty) return;
    if (result.isNotEmpty && result.last['role'] == role) {
      result[result.length - 1] = {
        'role': role,
        'content': '${result.last['content']}\n\n$text',
      };
    } else {
      result.add({'role': role, 'content': text});
    }
  }

  var seenUser = false;
  for (final message in history) {
    if (message.isError || message.isDeleted) continue;
    if (message.role == MessageRole.system) continue;
    if (message.role == MessageRole.assistant && !seenUser) continue;
    if (message.role == MessageRole.user) seenUser = true;
    final cleaned = message.role == MessageRole.assistant
        ? stripThinkingBlocks(message.content)
        : message.content;
    append(message.role.wireName, cleaned);
  }
  return result;
}

/// Removes the oldest conversational turn while preserving the system prompt
/// and the newest user turn for as long as possible. Returns false when no
/// further trimming is possible.
///
/// Used by the worker isolate when a prompt exceeds the model context window.
bool trimOldestPromptTurn(List<List<String>> messages) {
  if (messages.length <= 1) return false;
  final systemCount = messages.takeWhile((m) => m[0] == 'system').length;
  if (systemCount >= messages.length) {
    messages.removeAt(0);
    return true;
  }
  final firstNonSystem = systemCount;
  final nonSystemCount = messages.length - firstNonSystem;
  if (nonSystemCount > 1) {
    messages.removeAt(firstNonSystem);
    // Drop the assistant reply that followed the removed user turn.
    if (firstNonSystem < messages.length &&
        messages[firstNonSystem][0] == 'assistant') {
      messages.removeAt(firstNonSystem);
    }
    return true;
  }
  // Only the newest turn remains after the system prompt: drop the system
  // prompt next. Without one, nothing else can be trimmed safely.
  if (systemCount > 0) {
    messages.removeAt(0);
    return true;
  }
  return false;
}

/// Builds a concise conversation title from the first user message.
String makeConversationTitle(String text) {
  final collapsed = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.isEmpty) return 'New chat';
  const maxLength = 48;
  if (collapsed.length <= maxLength) return collapsed;
  final cut = collapsed.substring(0, maxLength);
  final lastSpace = cut.lastIndexOf(' ');
  final trimmed = lastSpace > 24 ? cut.substring(0, lastSpace) : cut;
  return '$trimmed…';
}
