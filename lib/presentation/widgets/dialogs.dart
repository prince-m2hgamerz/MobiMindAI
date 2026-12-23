import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'liquid_glass.dart';

/// Liquid Glass wrapper for alert dialogs. Respects [GlassEffectsScope] so
/// low-transparency and overheating devices skip the GPU blur pass.
Widget _glassDialog({
  required BuildContext context,
  required Widget child,
}) {
  final isDark = context.isDark;
  final reduce = GlassEffectsScope.shouldReduce(context);
  final surface = Container(
    decoration: BoxDecoration(
      color: isDark
          ? const Color(0xFF1E1E24).withValues(alpha: reduce ? 0.98 : 0.90)
          : const Color(0xFFFFFFFF).withValues(alpha: reduce ? 0.98 : 0.92),
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: context.glassRimBright, width: 1.0),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.44 : 0.12),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: child,
  );
  return Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: reduce
          ? ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: surface,
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: surface,
              ),
            ),
    ),
  );
}

/// Shows a confirmation dialog and resolves to true only when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: context.colors.scrim,
    builder: (dialogContext) {
      final colors = dialogContext.colors;
      final texts = dialogContext.texts;
      return _glassDialog(
        context: dialogContext,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: texts.headlineSmall?.copyWith(fontSize: 21),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: texts.bodyMedium?.copyWith(
                  color: colors.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.inkSecondary,
                    ),
                    child: Text(cancelLabel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      backgroundColor: destructive
                          ? colors.danger
                          : colors.accent,
                      foregroundColor: colors.onAccent,
                    ),
                    child: Text(confirmLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Shows a single-field text dialog. Resolves to the trimmed text, or null if
/// cancelled. When [allowEmpty] is false, an empty value is rejected inline.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  String? message,
  String initialValue = '',
  required String label,
  String confirmLabel = 'Save',
  int maxLines = 1,
  int? maxLength,
  String? helperText,
  bool allowEmpty = false,
  TextInputType? keyboardType,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextInputDialog(
      title: title,
      message: message,
      initialValue: initialValue,
      label: label,
      confirmLabel: confirmLabel,
      maxLines: maxLines,
      maxLength: maxLength,
      helperText: helperText,
      allowEmpty: allowEmpty,
      keyboardType: keyboardType,
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.message,
    required this.initialValue,
    required this.label,
    required this.confirmLabel,
    required this.maxLines,
    required this.maxLength,
    required this.helperText,
    required this.allowEmpty,
    required this.keyboardType,
  });

  final String title;
  final String? message;
  final String initialValue;
  final String label;
  final String confirmLabel;
  final int maxLines;
  final int? maxLength;
  final String? helperText;
  final bool allowEmpty;
  final TextInputType? keyboardType;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (!widget.allowEmpty && value.isEmpty) {
      setState(() => _error = 'This field cannot be empty.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _glassDialog(
      context: context,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: context.texts.headlineSmall?.copyWith(fontSize: 21),
            ),
            const SizedBox(height: 12),
            if (widget.message != null) ...[
              Text(
                widget.message!,
                style: context.texts.bodyMedium?.copyWith(
                  color: colors.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: widget.maxLines,
              minLines: widget.maxLines > 1 ? 2 : 1,
              maxLength: widget.maxLength,
              keyboardType: widget.keyboardType,
              textInputAction: widget.maxLines == 1
                  ? TextInputAction.done
                  : TextInputAction.newline,
              onSubmitted: widget.maxLines == 1 ? (_) => _submit() : null,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                labelText: widget.label,
                helperText: widget.helperText,
                helperMaxLines: 3,
                errorText: _error,
                counterText: '',
                alignLabelWithHint: widget.maxLines > 1,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.inkSecondary,
                  ),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                  ),
                  child: Text(widget.confirmLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows a floating snack bar with an icon in the theme's inverse colors.
void showAppSnack(BuildContext context, String message, {bool isError = false}) {
  final messenger = ScaffoldMessenger.of(context);
  final contentColor =
      Theme.of(context).snackBarTheme.contentTextStyle?.color ??
      context.colors.background;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: Duration(seconds: isError ? 5 : 3),
      content: Row(
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 18,
            color: contentColor,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}
