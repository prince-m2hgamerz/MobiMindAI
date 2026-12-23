import 'package:flutter_test/flutter_test.dart';
import 'package:mobimind/domain/chat/prompt_builder.dart';
import 'package:mobimind/domain/models/chat_models.dart';

ChatMessage _msg(
  MessageRole role,
  String content, {
  String id = 'm',
  bool isError = false,
  int? deletedAt,
}) {
  return ChatMessage(
    id: id,
    conversationId: 'c1',
    role: role,
    content: content,
    createdAt: 1,
    updatedAt: 1,
    isError: isError,
    deletedAt: deletedAt,
  );
}

void main() {
  group('buildChatPrompt', () {
    test('prepends the trimmed system prompt and keeps a user/assistant chat', () {
      final prompt = buildChatPrompt(
        systemPrompt: '  Be brief.  ',
        history: [
          _msg(MessageRole.user, 'Hello', id: '1'),
          _msg(MessageRole.assistant, 'Hi there', id: '2'),
        ],
      );
      expect(prompt, [
        {'role': 'system', 'content': 'Be brief.'},
        {'role': 'user', 'content': 'Hello'},
        {'role': 'assistant', 'content': 'Hi there'},
      ]);
    });

    test('omits a blank system prompt', () {
      final prompt = buildChatPrompt(
        systemPrompt: '   ',
        history: [_msg(MessageRole.user, 'Hello')],
      );
      expect(prompt, [
        {'role': 'user', 'content': 'Hello'},
      ]);
    });

    test('drops error rows, tombstones, system rows and empty messages', () {
      final prompt = buildChatPrompt(
        systemPrompt: 'System',
        history: [
          _msg(MessageRole.system, 'Old stored system prompt'),
          _msg(MessageRole.user, 'First question'),
          _msg(MessageRole.assistant, 'Failed reply', isError: true),
          _msg(MessageRole.assistant, 'Deleted reply', deletedAt: 5),
          _msg(MessageRole.assistant, '   '),
          _msg(MessageRole.assistant, 'Real reply'),
          _msg(MessageRole.user, 'Second question', deletedAt: 9),
        ],
      );
      expect(prompt, [
        {'role': 'system', 'content': 'System'},
        {'role': 'user', 'content': 'First question'},
        {'role': 'assistant', 'content': 'Real reply'},
      ]);
    });

    test('skips leading assistant messages until the first user message', () {
      final prompt = buildChatPrompt(
        systemPrompt: 'System',
        history: [
          _msg(MessageRole.assistant, 'Orphaned reply'),
          _msg(MessageRole.assistant, 'Another orphan'),
          _msg(MessageRole.user, 'Question'),
          _msg(MessageRole.assistant, 'Answer'),
        ],
      );
      expect(prompt, [
        {'role': 'system', 'content': 'System'},
        {'role': 'user', 'content': 'Question'},
        {'role': 'assistant', 'content': 'Answer'},
      ]);
    });

    test('merges consecutive messages with the same role', () {
      final prompt = buildChatPrompt(
        systemPrompt: 'System',
        history: [
          _msg(MessageRole.user, 'Part one'),
          _msg(MessageRole.user, 'Part two', id: 'm2'),
          _msg(MessageRole.assistant, 'A1'),
          _msg(MessageRole.assistant, 'A2', id: 'm3'),
        ],
      );
      expect(prompt, [
        {'role': 'system', 'content': 'System'},
        {'role': 'user', 'content': 'Part one\n\nPart two'},
        {'role': 'assistant', 'content': 'A1\n\nA2'},
      ]);
    });

    test('does not merge the system prompt with a leading system role row', () {
      final prompt = buildChatPrompt(
        systemPrompt: 'Prompt',
        history: [_msg(MessageRole.user, 'Only user')],
      );
      expect(prompt.first, {'role': 'system', 'content': 'Prompt'});
      expect(prompt.length, 2);

      final empty = buildChatPrompt(systemPrompt: '', history: const []);
      expect(empty, isEmpty);
    });
  });

  group('trimOldestPromptTurn', () {
    test('removes the oldest user turn and its assistant reply', () {
      final messages = [
        ['system', 'Sys'],
        ['user', 'U1'],
        ['assistant', 'A1'],
        ['user', 'U2'],
        ['assistant', 'A2'],
      ];
      expect(trimOldestPromptTurn(messages), isTrue);
      expect(messages, [
        ['system', 'Sys'],
        ['user', 'U2'],
        ['assistant', 'A2'],
      ]);
    });

    test('removes only the user message when no reply followed it', () {
      final messages = [
        ['system', 'Sys'],
        ['user', 'U1'],
        ['user', 'U2'],
      ];
      expect(trimOldestPromptTurn(messages), isTrue);
      expect(messages, [
        ['system', 'Sys'],
        ['user', 'U2'],
      ]);
    });

    test('drops the system prompt when only the newest turn remains', () {
      final messages = [
        ['system', 'Sys'],
        ['user', 'U1'],
      ];
      expect(trimOldestPromptTurn(messages), isTrue);
      expect(messages, [
        ['user', 'U1'],
      ]);
      expect(trimOldestPromptTurn(messages), isFalse);
    });

    test('trims without a system prompt', () {
      final messages = [
        ['user', 'U1'],
        ['assistant', 'A1'],
        ['user', 'U2'],
      ];
      expect(trimOldestPromptTurn(messages), isTrue);
      expect(messages, [
        ['user', 'U2'],
      ]);
      expect(trimOldestPromptTurn(messages), isFalse);
    });

    test('returns false for single-message and system-only lists safely', () {
      final single = [
        ['user', 'Only'],
      ];
      expect(trimOldestPromptTurn(single), isFalse);

      final empty = <List<String>>[];
      expect(trimOldestPromptTurn(empty), isFalse);

      final onlySystem = [
        ['system', 'Sys'],
      ];
      expect(trimOldestPromptTurn(onlySystem), isFalse);

      final twoSystems = [
        ['system', 'S1'],
        ['system', 'S2'],
      ];
      expect(trimOldestPromptTurn(twoSystems), isTrue);
      expect(twoSystems, [
        ['system', 'S2'],
      ]);
    });
  });

  group('makeConversationTitle', () {
    String rep(String s, int n) => List.filled(n, s).join();

    test('returns the fallback for blank input', () {
      expect(makeConversationTitle(''), 'New chat');
      expect(makeConversationTitle('   \n\t '), 'New chat');
    });

    test('collapses whitespace and keeps short titles intact', () {
      expect(
        makeConversationTitle('  Explain   gravity\nsimply  '),
        'Explain gravity simply',
      );
      final exactly48 = rep('a', 48);
      expect(makeConversationTitle(exactly48), exactly48);
    });

    test('cuts long titles at a word boundary when reasonable', () {
      final input = '${rep('a', 30)} ${rep('b', 30)}';
      expect(makeConversationTitle(input), '${rep('a', 30)}…');
    });

    test('hard-cuts long unbroken titles at 48 characters', () {
      final input = rep('c', 60);
      expect(makeConversationTitle(input), '${rep('c', 48)}…');
    });

    test('hard-cuts when the last space is too early to be useful', () {
      final input = '${rep('a', 20)} ${rep('b', 40)}';
      final expected = '${input.substring(0, 48)}…';
      expect(makeConversationTitle(input), expected);
    });
  });
}
