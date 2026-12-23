import 'package:flutter_test/flutter_test.dart';
import 'package:mobimind/domain/chat/prompt_builder.dart';
import 'package:mobimind/domain/chat/thinking_parser.dart';
import 'package:mobimind/domain/models/chat_models.dart';

ChatMessage _msg(
  MessageRole role,
  String content, {
  String id = 'm',
}) {
  return ChatMessage(
    id: id,
    conversationId: 'c1',
    role: role,
    content: content,
    createdAt: 1,
    updatedAt: 1,
  );
}

void main() {
  group('isThinkingModelFamily', () {
    test('detects Qwen3 and SmolLM3 case-insensitively', () {
      expect(isThinkingModelFamily('Qwen3'), isTrue);
      expect(isThinkingModelFamily('qwen3'), isTrue);
      expect(isThinkingModelFamily('SmolLM3'), isTrue);
      expect(isThinkingModelFamily('  smollm3 '), isTrue);
      expect(isThinkingModelFamily('Qwen2.5'), isFalse);
      expect(isThinkingModelFamily('Gemma 3'), isFalse);
      expect(isThinkingModelFamily('Llama 3.2'), isFalse);
    });
  });

  group('parseThinkingResponse', () {
    test('strips empty <think> </think> blocks cleanly', () {
      final parsed = parseThinkingResponse('<think> </think>', isComplete: true);
      expect(parsed.answer, isEmpty);
      expect(parsed.thinking, isEmpty);
      expect(parsed.sawThinkTag, isTrue);
      expect(parsed.isOnlyEmptyThink, isTrue);
    });

    test('strips <think>...</think> and keeps the final answer', () {
      final parsed = parseThinkingResponse(
        '<think>\nLet me reason.\n2 + 2 = 4.\n</think>\n\nThe answer is 4.',
        isComplete: true,
      );
      expect(parsed.answer, 'The answer is 4.');
      expect(parsed.thinking, 'Let me reason.\n2 + 2 = 4.');
      expect(parsed.isInsideThinking, isFalse);
      expect(parsed.hasAnswer, isTrue);
      expect(parsed.hasThinking, isTrue);
    });

    test('handles unclosed <think> during streaming and hides partial tags', () {
      final mid = parseThinkingResponse('<think>Working it out', isComplete: false);
      expect(mid.answer, isEmpty);
      expect(mid.isInsideThinking, isTrue);
      expect(mid.thinking, 'Working it out');

      final partial = parseThinkingResponse('Hello <thi', isComplete: false);
      expect(partial.answer, 'Hello ');
      expect(partial.isInsideThinking, isFalse);

      final complete = parseThinkingResponse('Hello <thi', isComplete: true);
      expect(complete.answer, 'Hello <thi');
    });

    test('handles stray closing </think> tag and alternate <thought> tag', () {
      final stray = parseThinkingResponse('</think>\nHello there!', isComplete: true);
      expect(stray.answer, 'Hello there!');
      expect(stray.sawThinkTag, isTrue);

      final thought = parseThinkingResponse(
        '<thought>hmm</thought>Ready!',
        isComplete: true,
      );
      expect(thought.answer, 'Ready!');
      expect(thought.thinking, 'hmm');
    });

    test('leaves normal answers untouched', () {
      final plain = parseThinkingResponse('Just a normal reply.', isComplete: true);
      expect(plain.answer, 'Just a normal reply.');
      expect(plain.thinking, isEmpty);
      expect(plain.sawThinkTag, isFalse);
    });
  });

  group('buildChatPrompt strips prior think tags', () {
    test('drops historical empty <think> </think> assistant rows', () {
      final prompt = buildChatPrompt(
        systemPrompt: 'System',
        history: [
          _msg(MessageRole.user, 'Hi', id: '1'),
          _msg(MessageRole.assistant, '<think> </think>', id: '2'),
          _msg(MessageRole.user, 'Are you there?', id: '3'),
          _msg(MessageRole.assistant, '<think>ok</think>\nYes!', id: '4'),
        ],
      );
      expect(prompt, [
        {'role': 'system', 'content': 'System'},
        {'role': 'user', 'content': 'Hi\n\nAre you there?'},
        {'role': 'assistant', 'content': 'Yes!'},
      ]);
    });
  });
}
