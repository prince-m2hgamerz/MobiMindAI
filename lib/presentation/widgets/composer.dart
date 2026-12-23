import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'liquid_glass.dart';

/// Floating Apple iOS Liquid Glass message composer shared by Home and Chat.
///
/// Features real optical frosted blur, directional specular inner rim, smooth
/// terracotta focus glow, optional embedded [leading] pill (model switcher),
/// and a tactile morphing Send / Stop squircle button.
class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hintText,
    required this.onSend,
    this.onStop,
    this.isGenerating = false,
    this.enabled = true,
    this.minLines = 1,
    this.maxLines = 5,
    this.autofocus = false,
    this.helperText,
    this.leading,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 12, 12),
    this.visualDensity = VisualDensity.standard,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String> onSend;
  final VoidCallback? onStop;
  final bool isGenerating;
  final bool enabled;
  final int minLines;
  final int maxLines;
  final bool autofocus;
  final String? helperText;
  final Widget? leading;
  final EdgeInsetsGeometry padding;
  final VisualDensity visualDensity;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  FocusNode? _ownedFocus;
  bool _focused = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(covariant ChatComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
    final oldFocus = oldWidget.focusNode ?? _ownedFocus;
    if (oldFocus != _focusNode) {
      oldFocus?.removeListener(_onFocus);
      _focusNode.addListener(_onFocus);
      if (oldFocus != null) _focused = false;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    widget.controller.removeListener(_onText);
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (!mounted) return;
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _onText() {
    if (!mounted) return;
    setState(() {});
  }

  void _send() {
    final text = widget.controller.text.trim();
    if (text.isEmpty || !widget.enabled || widget.isGenerating) return;
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasText = widget.controller.text.trim().isNotEmpty;
    final canSend = hasText && widget.enabled && !widget.isGenerating;
    final isDark = context.isDark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: _focused && widget.enabled
            ? [
                BoxShadow(
                  color: colors.accent.withValues(alpha: isDark ? 0.20 : 0.12),
                  blurRadius: 22,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: RepaintBoundary(
        child: GlassSurface(
          radius: 28,
          useBlur: true,
          blur: 14,
          padding: widget.padding,
          tintColor: context.glassFillStrong,
          borderColor: _focused && widget.enabled
              ? colors.accent.withValues(alpha: 0.65)
              : null,
          borderWidth: _focused && widget.enabled ? 1.2 : 0.85,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              minLines: widget.minLines,
              maxLines: widget.maxLines,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              textCapitalization: TextCapitalization.sentences,
              style: context.texts.bodyLarge?.copyWith(
                fontSize: 15.5,
                height: 1.5,
                color: widget.enabled ? colors.ink : colors.inkTertiary,
              ),
              decoration: InputDecoration(
                hintText: widget.hintText,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintStyle: context.texts.bodyLarge?.copyWith(
                  fontSize: 15.5,
                  height: 1.5,
                  color: colors.inkTertiary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.leading != null) ...[
                  Flexible(child: widget.leading!),
                  const SizedBox(width: 8),
                  const Spacer(),
                ] else
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Row(
                        children: [
                          if (widget.helperText != null) ...[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: colors.inkTertiary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                widget.helperText!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.labelSmall?.copyWith(
                                  color: colors.inkTertiary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                const SizedBox(width: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: widget.isGenerating
                      ? _ActionButton(
                          key: const ValueKey('stop'),
                          tooltip: 'Stop generating',
                          background: colors.ink,
                          foreground: colors.background,
                          icon: Icons.stop_rounded,
                          onTap: widget.onStop,
                        )
                      : _ActionButton(
                          key: const ValueKey('send'),
                          tooltip: 'Send message',
                          background:
                              canSend ? colors.accent : colors.surfaceAlt,
                          foreground:
                              canSend ? colors.onAccent : colors.inkTertiary,
                          icon: Icons.arrow_upward_rounded,
                          onTap: canSend ? _send : null,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.tooltip,
    required this.background,
    required this.foreground,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final Color background;
  final Color foreground;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: tooltip,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
            boxShadow: onTap != null
                ? [
                    BoxShadow(
                      color: background.withValues(alpha: 0.34),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Icon(icon, size: 20, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
