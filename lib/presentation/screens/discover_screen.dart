import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/draft_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';

enum _PromptCategory {
  all('All'),
  learn('Learn'),
  write('Write'),
  code('Code'),
  plan('Plan'),
  ideas('Ideas');

  const _PromptCategory(this.label);
  final String label;
}

class _PromptCardData {
  const _PromptCardData({
    required this.category,
    required this.icon,
    required this.title,
    required this.description,
    required this.prompt,
  });

  final _PromptCategory category;
  final IconData icon;
  final String title;
  final String description;
  final String prompt;
}

/// Tab 4 — Discover prompt starters with strict left alignment, a single 20px
/// outer margin, four text styles, and equal-sized 2-column Liquid Glass cards.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  _PromptCategory _selected = _PromptCategory.all;

  static const List<_PromptCardData> _prompts = [
    _PromptCardData(
      category: _PromptCategory.learn,
      icon: Icons.school_outlined,
      title: 'Explain simply',
      description: 'Understand any tough topic in plain, everyday words.',
      prompt:
          'Explain how neural networks learn, in simple terms a beginner can follow. Use one everyday analogy.',
    ),
    _PromptCardData(
      category: _PromptCategory.learn,
      icon: Icons.summarize_outlined,
      title: 'Quick summary',
      description: 'Turn a long topic into five short bullet points.',
      prompt:
          'Give me a clear 5-point summary of what I should know about climate change, written for a curious reader.',
    ),
    _PromptCardData(
      category: _PromptCategory.learn,
      icon: Icons.translate_rounded,
      title: 'Practice language',
      description: 'Chat casually and get gentle corrections as you go.',
      prompt:
          'Let’s practice conversational Spanish. Ask me one simple question at a time and gently correct my mistakes.',
    ),
    _PromptCardData(
      category: _PromptCategory.write,
      icon: Icons.mail_outline_rounded,
      title: 'Draft an email',
      description: 'Write a polite, clear message ready to send.',
      prompt:
          'Draft a polite, concise email asking a client to move our meeting to next week. Keep it under 120 words.',
    ),
    _PromptCardData(
      category: _PromptCategory.write,
      icon: Icons.edit_outlined,
      title: 'Make it clearer',
      description: 'Tighten messy text while keeping your exact meaning.',
      prompt:
          'Rewrite this paragraph to be clearer and shorter while keeping the meaning: I wanted to reach out to let you know we might need to reschedule.',
    ),
    _PromptCardData(
      category: _PromptCategory.write,
      icon: Icons.person_outline_rounded,
      title: 'Short bio',
      description: 'Turn rough notes into a friendly 50-word intro.',
      prompt:
          'Turn these notes about me into a friendly 50-word bio: [paste your notes here].',
    ),
    _PromptCardData(
      category: _PromptCategory.code,
      icon: Icons.bug_report_outlined,
      title: 'Fix an error',
      description: 'Paste any error and learn how to fix it step by step.',
      prompt:
          'I’ll paste an error message and the code. Explain what it means and how to fix it step by step.',
    ),
    _PromptCardData(
      category: _PromptCategory.code,
      icon: Icons.code_rounded,
      title: 'Small script',
      description: 'Create a simple script with clear comments inside.',
      prompt:
          'Write a short Python script that renames every file in a folder to lowercase. Add brief comments explaining each step.',
    ),
    _PromptCardData(
      category: _PromptCategory.code,
      icon: Icons.rate_review_outlined,
      title: 'Review code',
      description: 'Spot bugs and cleaner ways to write a function.',
      prompt:
          'Review this function for bugs and readability, then suggest improvements. I’ll paste it next.',
    ),
    _PromptCardData(
      category: _PromptCategory.plan,
      icon: Icons.calendar_today_outlined,
      title: 'Plan my week',
      description: 'Build a balanced schedule around your top goals.',
      prompt:
          'Help me plan a balanced week. Ask me three questions about my priorities first, then suggest a simple day-by-day schedule.',
    ),
    _PromptCardData(
      category: _PromptCategory.plan,
      icon: Icons.groups_outlined,
      title: 'Meeting prep',
      description: 'Draft a short agenda and smart questions to ask.',
      prompt:
          'I have a 30-minute meeting about a project delay. Help me prepare a short agenda and three useful questions to ask.',
    ),
    _PromptCardData(
      category: _PromptCategory.plan,
      icon: Icons.balance_rounded,
      title: 'Compare options',
      description: 'Weigh pros and cons before making a decision.',
      prompt:
          'I’m deciding between two options and I’ll describe them next. Give me a balanced list of questions to ask myself before choosing.',
    ),
    _PromptCardData(
      category: _PromptCategory.ideas,
      icon: Icons.lightbulb_outline_rounded,
      title: 'Name ideas',
      description: 'Brainstorm catchy names with quick reasons why.',
      prompt:
          'Suggest 10 memorable names for a small offline note-taking app, with a one-line reason for each.',
    ),
    _PromptCardData(
      category: _PromptCategory.ideas,
      icon: Icons.auto_stories_outlined,
      title: 'Start a story',
      description: 'Kick off a creative story and pick where it goes.',
      prompt:
          'Write the opening paragraph of a cozy mystery set in a small coastal town, then ask me where the story should go next.',
    ),
    _PromptCardData(
      category: _PromptCategory.ideas,
      icon: Icons.weekend_outlined,
      title: 'Weekend plans',
      description: 'Find easy, low-cost ideas for your free time.',
      prompt:
          'Suggest five low-cost weekend activities that don’t need a car, and explain who each one suits best.',
    ),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _usePrompt(_PromptCardData item) {
    ref.read(draftPromptProvider.notifier).set(item.prompt);
    context.go('/chat');
    showAppSnack(context, 'Added to New Chat — edit it or tap Send.');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;

    // Strict 4-text-style system required for Discover.
    final pageTitleStyle = TextStyle(
      fontFamily: AppTheme.fontSans,
      fontSize: 34,
      fontWeight: FontWeight.w700,
      height: 1.12,
      letterSpacing: -0.7,
      color: colors.ink,
    );
    final sectionHeadingStyle = TextStyle(
      fontFamily: AppTheme.fontSans,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.3,
      color: colors.ink,
    );
    final cardTitleStyle = TextStyle(
      fontFamily: AppTheme.fontSans,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.25,
      letterSpacing: -0.2,
      color: colors.ink,
    );
    final descriptionStyle = TextStyle(
      fontFamily: AppTheme.fontSans,
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: colors.inkSecondary,
    );

    final q = _query.trim().toLowerCase();
    final filtered = _prompts.where((item) {
      if (_selected != _PromptCategory.all && item.category != _selected) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.title.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          item.category.label.toLowerCase().contains(q);
    }).toList(growable: false);

    // Fixed equal card height scaled safely for accessibility font sizes so
    // text never overlaps, clips, or touches card edges.
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cardHeight =
        16 + // top padding
        24 + // icon height
        8 + // gap below icon
        (16 * 1.25 * textScale) + // 1-line title
        4 + // gap below title
        (13 * 1.35 * 2 * textScale) + // 2-line description
        16 + // bottom padding
        4; // optical safety breathing room

    final sectionLabel = _selected == _PromptCategory.all
        ? 'Prompts'
        : _selected.label;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Title and subtitle
                    Text(
                      'Discover',
                      textAlign: TextAlign.left,
                      style: pageTitleStyle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap an idea to start chatting right away.',
                      textAlign: TextAlign.left,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: descriptionStyle,
                    ),
                    const SizedBox(height: 24),

                    // 2. Search bar
                    TextField(
                      controller: _search,
                      textAlign: TextAlign.left,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      style: descriptionStyle.copyWith(color: colors.ink),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: context.glassFillStrong,
                        hintText: 'Search prompt ideas',
                        hintStyle: descriptionStyle.copyWith(
                          color: colors.inkTertiary,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: colors.inkTertiary,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: colors.inkSecondary,
                                ),
                                onPressed: () {
                                  _search.clear();
                                  setState(() => _query = '');
                                },
                              ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          borderSide: BorderSide(color: context.glassRimBright),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          borderSide: BorderSide(color: context.glassRimBright),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          borderSide: BorderSide(
                            color: colors.accent,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // 3. Category chips in one horizontal scrollable row (exact 20px left edge)
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (var i = 0; i < _PromptCategory.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _DiscoverChip(
                        label: _PromptCategory.values[i].label,
                        selected: _selected == _PromptCategory.values[i],
                        style: descriptionStyle,
                        onTap: () => setState(
                          () => _selected = _PromptCategory.values[i],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // 4. Section heading + 2-column grid of equal prompt cards
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Text(
                  sectionLabel,
                  textAlign: TextAlign.left,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sectionHeadingStyle,
                ),
              ),
            ),

            if (filtered.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  AppSpacing.tabBarClearance + 20,
                ),
                sliver: SliverToBoxAdapter(
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 24,
                          color: colors.inkTertiary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No matching ideas',
                          textAlign: TextAlign.left,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: cardTitleStyle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try another keyword or switch the category above.',
                          textAlign: TextAlign.left,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: descriptionStyle,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  AppSpacing.tabBarClearance + 20,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: cardHeight,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = filtered[index];
                      return GlassCard(
                        padding: const EdgeInsets.all(16),
                        radius: AppRadius.lg,
                        onTap: () => _usePrompt(item),
                        semanticLabel: '${item.title}. ${item.description}',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Icon(
                              item.icon,
                              size: 24,
                              color: isDark
                                  ? colors.accentStrong
                                  : colors.accent,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.title,
                              textAlign: TextAlign.left,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: cardTitleStyle,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.description,
                              textAlign: TextAlign.left,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: descriptionStyle,
                            ),
                          ],
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscoverChip extends StatelessWidget {
  const _DiscoverChip({
    required this.label,
    required this.selected,
    required this.style,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? colors.ink
                : (isDark
                      ? const Color(0xFF1B1B22).withValues(alpha: 0.86)
                      : const Color(0xFFFFFFFF).withValues(alpha: 0.88)),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? colors.ink : context.glassRimBright,
              width: 0.85,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.left,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(
              color: selected ? colors.background : colors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
