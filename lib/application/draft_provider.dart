import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Carries a prompt chosen in Discover (or elsewhere) into the New Chat
/// composer. The composer consumes it once and leaves it editable.
final draftPromptProvider = NotifierProvider<DraftPromptController, String>(
  DraftPromptController.new,
);

class DraftPromptController extends Notifier<String> {
  @override
  String build() => '';

  void set(String text) => state = text;

  String consume() {
    final text = state;
    if (text.isNotEmpty) state = '';
    return text;
  }

  void clear() => state = '';
}
