import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:highlight/highlight.dart' as hl;
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Renders assistant markdown (headings, lists, quotes, tables, code blocks
/// with syntax highlighting) using the app's design system.
///
/// Built on the `markdown` AST rather than WebView/HTML, so it works fully
/// offline and inside a `SelectionArea`.
class MarkdownView extends StatelessWidget {
  const MarkdownView({
    super.key,
    required this.data,
    this.baseStyle,
    this.selectable = false,
    this.isStreaming = false,
  });

  final String data;
  final TextStyle? baseStyle;

  /// Wraps the output in a [SelectionArea] when true. Chat bubbles enable this
  /// once; nested SelectionAreas are avoided.
  final bool selectable;

  /// When true, defers expensive syntax highlighting inside code blocks until
  /// streaming finishes so UI frames stay locked at 60–120 fps.
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = context.texts;
    final colors = context.colors;
    final effective = baseStyle ??
        theme.bodyLarge?.copyWith(fontSize: 15.5, height: 1.65, color: colors.ink) ??
        const TextStyle(fontSize: 15.5, height: 1.65);

    List<md.Node> nodes;
    try {
      nodes = md.Document(
        extensionSet: md.ExtensionSet.gitHubFlavored,
        encodeHtml: false,
      ).parse(data);
    } catch (_) {
      nodes = [md.Text(data)];
    }

    final builder = _MarkdownBuilder(colors: colors, isStreaming: isStreaming);
    final children = <Widget>[];
    for (var i = 0; i < nodes.length; i++) {
      final node = nodes[i];
      final widget = builder.buildBlock(node, effective);
      if (widget == null) continue;
      children.add(widget);
      if (i != nodes.length - 1) {
        children.add(SizedBox(height: builder.gapAfter(node)));
      }
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
    return selectable ? SelectionArea(child: content) : content;
  }
}

class _MarkdownBuilder {
  _MarkdownBuilder({required this.colors, required this.isStreaming});

  final AppColors colors;
  final bool isStreaming;

  double gapAfter(md.Node node) {
    if (node is md.Element) {
      switch (node.tag) {
        case 'h1':
        case 'h2':
        case 'h3':
        case 'h4':
        case 'h5':
        case 'h6':
          return 12;
        case 'pre':
        case 'table':
        case 'blockquote':
        case 'ul':
        case 'ol':
          return 14;
        case 'hr':
          return 14;
        default:
          return 11;
      }
    }
    return 11;
  }

  Widget? buildBlock(md.Node node, TextStyle style, {bool muted = false}) {
    final textColor = muted ? colors.inkSecondary : style.color;
    if (node is md.Text) {
      final text = node.text.trim();
      if (text.isEmpty) return null;
      return Text.rich(TextSpan(children: [_span(text, style.copyWith(color: textColor))]));
    }
    if (node is! md.Element) {
      final text = node.textContent.trim();
      if (text.isEmpty) return null;
      return Text(text, style: style.copyWith(color: textColor));
    }

    switch (node.tag) {
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        return _heading(node, muted);
      case 'p':
        final spans = _inlineChildren(node, style.copyWith(color: textColor));
        if (spans.isEmpty) return null;
        return Text.rich(TextSpan(children: spans), style: style.copyWith(color: textColor));
      case 'pre':
        return _codeBlock(node);
      case 'blockquote':
        return _blockquote(node, style);
      case 'ul':
      case 'ol':
        return _list(node, style, muted: muted);
      case 'hr':
        return Container(height: 1, color: colors.border, margin: const EdgeInsets.symmetric(vertical: 2));
      case 'table':
        return _table(node, style);
      case 'ul_item':
      case 'li':
        final spans = _inlineChildren(node, style.copyWith(color: textColor));
        return Text.rich(TextSpan(children: spans), style: style.copyWith(color: textColor));
      default:
        final spans = _inlineChildren(node, style.copyWith(color: textColor));
        if (spans.isEmpty) return null;
        return Text.rich(TextSpan(children: spans), style: style.copyWith(color: textColor));
    }
  }

  Widget _heading(md.Element node, bool muted) {
    final (size, family, weight) = switch (node.tag) {
      'h1' => (25.0, AppTheme.fontSerif, FontWeight.w600),
      'h2' => (21.0, AppTheme.fontSerif, FontWeight.w600),
      'h3' => (18.5, AppTheme.fontSerif, FontWeight.w600),
      'h4' => (16.0, AppTheme.fontSans, FontWeight.w600),
      'h5' => (15.0, AppTheme.fontSans, FontWeight.w600),
      _ => (14.5, AppTheme.fontSans, FontWeight.w600),
    };
    final style = TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      height: 1.3,
      letterSpacing: family == AppTheme.fontSerif ? -0.3 : 0,
      color: muted ? colors.inkSecondary : colors.ink,
    );
    final spans = _inlineChildren(node, style);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text.rich(TextSpan(children: spans), style: style),
    );
  }

  Widget _codeBlock(md.Element node) {
    final codeEl = node.children?.whereType<md.Element>().where((e) => e.tag == 'code').firstOrNull;
    String language = '';
    String code;
    if (codeEl != null) {
      final cls = codeEl.attributes['class'] ?? '';
      for (final token in cls.split(' ')) {
        if (token.startsWith('language-')) {
          language = token.substring('language-'.length);
          break;
        }
      }
      code = codeEl.textContent;
    } else {
      code = node.textContent;
    }
    if (code.endsWith('\n')) code = code.substring(0, code.length - 1);
    return CodeBlock(code: code, language: language, skipHighlight: isStreaming);
  }

  Widget _blockquote(md.Element node, TextStyle style) {
    final children = <Widget>[];
    final childrenNodes = node.children ?? const <md.Node>[];
    for (var i = 0; i < childrenNodes.length; i++) {
      final child = buildBlock(childrenNodes[i], style, muted: true);
      if (child == null) continue;
      children.add(child);
      if (i != childrenNodes.length - 1) {
        children.add(SizedBox(height: gapAfter(childrenNodes[i])));
      }
    }
    return Container(
      padding: const EdgeInsets.only(left: 14, top: 2, bottom: 2),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: colors.accent.withValues(alpha: 0.75), width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _list(md.Element node, TextStyle style, {required bool muted, int depth = 0}) {
    final ordered = node.tag == 'ol';
    final start = ordered ? (int.tryParse(node.attributes['start'] ?? '') ?? 1) : 1;
    final items = (node.children ?? const <md.Node>[]).whereType<md.Element>().where((e) => e.tag == 'li').toList();
    final rows = <Widget>[];
    final textColor = muted ? colors.inkSecondary : style.color;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final marker = ordered ? '${start + i}.' : '•';
      final itemStyle = style.copyWith(color: textColor);
      final inlineSpans = <InlineSpan>[];
      final blocks = <Widget>[];
      final children = item.children ?? const <md.Node>[];
      for (final child in children) {
        if (child is md.Element && const {'p', 'ul', 'ol', 'pre', 'blockquote', 'table'}.contains(child.tag)) {
          if (child.tag == 'p') {
            inlineSpans.addAll(_inlineChildren(child, itemStyle));
            inlineSpans.add(const TextSpan(text: ' '));
          } else {
            final block = buildBlock(child, style, muted: muted);
            if (block != null) blocks.add(block);
          }
        } else {
          inlineSpans.add(_inline(child, itemStyle, muted: muted));
        }
      }
      // Trim a trailing space span introduced by loose paragraphs.
      if (inlineSpans.isNotEmpty && inlineSpans.last is TextSpan && (inlineSpans.last as TextSpan).text == ' ') {
        inlineSpans.removeLast();
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: ordered ? 28 : 20 + depth * 0.0,
                child: Text(
                  marker,
                  style: itemStyle.copyWith(
                    fontWeight: FontWeight.w600,
                    color: ordered ? colors.inkSecondary : colors.accent,
                    height: style.height ?? 1.65,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (inlineSpans.isNotEmpty)
                      Text.rich(TextSpan(children: inlineSpans), style: itemStyle),
                    for (var b = 0; b < blocks.length; b++)
                      Padding(padding: const EdgeInsets.only(top: 6), child: blocks[b]),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: depth == 0 ? 0 : 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: rows),
    );
  }

  Widget? _table(md.Element node, TextStyle style) {
    final headerRows = <md.Element>[];
    final bodyRows = <md.Element>[];
    for (final section in node.children ?? const <md.Node>[]) {
      if (section is! md.Element) continue;
      if (section.tag == 'thead') {
        headerRows.addAll((section.children ?? const <md.Node>[]).whereType<md.Element>().where((e) => e.tag == 'tr'));
      } else if (section.tag == 'tbody') {
        bodyRows.addAll((section.children ?? const <md.Node>[]).whereType<md.Element>().where((e) => e.tag == 'tr'));
      } else if (section.tag == 'tr') {
        bodyRows.add(section);
      }
    }
    if (headerRows.isEmpty && bodyRows.isEmpty) return null;

    List<Widget> cells(md.Element row, {required bool header}) {
      final result = <Widget>[];
      for (final cell in (row.children ?? const <md.Node>[]).whereType<md.Element>()) {
        final cellStyle = style.copyWith(
          fontSize: 13.5,
          height: 1.4,
          fontWeight: header ? FontWeight.w600 : FontWeight.w400,
          color: colors.ink,
        );
        result.add(
          Container(
            constraints: const BoxConstraints(minWidth: 72, maxWidth: 280),
            color: header ? colors.surfaceAlt : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Text.rich(TextSpan(children: _inlineChildren(cell, cellStyle)), style: cellStyle),
          ),
        );
      }
      return result;
    }

    final rows = <TableRow>[
      for (final row in headerRows) TableRow(children: cells(row, header: true)),
      for (final row in bodyRows) TableRow(children: cells(row, header: false)),
    ];
    if (rows.isEmpty) return null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.88),
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder(
              horizontalInside: BorderSide(color: colors.border, width: 1),
              verticalInside: BorderSide(color: colors.border, width: 1),
            ),
            children: rows,
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _inlineChildren(md.Element el, TextStyle style, {bool muted = false}) {
    final spans = <InlineSpan>[];
    for (final child in el.children ?? const <md.Node>[]) {
      spans.add(_inline(child, style, muted: muted));
    }
    return spans;
  }

  InlineSpan _inline(md.Node node, TextStyle style, {bool muted = false}) {
    if (node is md.Text) {
      // Preserve intentional line breaks inside paragraphs, collapse other
      // whitespace runs that markdown leaves in soft-wrapped source.
      final text = node.text.replaceAll(RegExp(r'[ \t]*\n[ \t]*'), ' ');
      return _span(text, style);
    }
    if (node is md.UnparsedContent) {
      return _span(node.textContent, style);
    }
    if (node is! md.Element) {
      return _span(node.textContent, style);
    }
    switch (node.tag) {
      case 'strong':
      case 'b':
        return _wrapInline(node, style.copyWith(fontWeight: FontWeight.w700), muted: muted);
      case 'em':
      case 'i':
        return _wrapInline(node, style.copyWith(fontStyle: FontStyle.italic), muted: muted);
      case 'del':
      case 's':
        return _wrapInline(node, style.copyWith(decoration: TextDecoration.lineThrough), muted: muted);
      case 'code':
        final inlineStyle = style.copyWith(
          fontFamily: AppTheme.fontMono,
          fontSize: (style.fontSize ?? 15.5) * 0.88,
          height: 1.4,
          backgroundColor: colors.codeInlineBackground,
          color: colors.ink,
        );
        return TextSpan(text: node.textContent, style: inlineStyle);
      case 'a':
        final linkStyle = style.copyWith(
          color: colors.accentStrong,
          fontWeight: FontWeight.w500,
          decoration: TextDecoration.underline,
          decorationColor: colors.accent.withValues(alpha: 0.45),
          decorationThickness: 1.2,
        );
        return _wrapInline(node, linkStyle, muted: muted);
      case 'br':
        return const TextSpan(text: '\n');
      case 'img':
        final alt = node.attributes['alt']?.trim();
        return _span(
          alt == null || alt.isEmpty ? '[image]' : '[image: $alt]',
          style.copyWith(color: colors.inkTertiary, fontStyle: FontStyle.italic),
        );
      case 'input':
        final checked = node.attributes.containsKey('checked');
        return WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Icon(
              checked ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
              size: 17,
              color: checked ? colors.accent : colors.inkTertiary,
            ),
          ),
        );
      default:
        return _wrapInline(node, style, muted: muted);
    }
  }

  InlineSpan _wrapInline(md.Element el, TextStyle style, {bool muted = false}) {
    final children = <InlineSpan>[];
    for (final child in el.children ?? const <md.Node>[]) {
      final span = _inline(child, style, muted: muted);
      if (span is TextSpan && (span.text == null || span.text!.isEmpty) && (span.children == null || span.children!.isEmpty)) {
        continue;
      }
      children.add(span);
    }
    return TextSpan(style: style, children: children);
  }

  TextSpan _span(String text, TextStyle style) => TextSpan(text: text, style: style);
}

/// Fenced code block with a copy button and highlight.js-style token colors.
class CodeBlock extends StatefulWidget {
  const CodeBlock({
    super.key,
    required this.code,
    this.language = '',
    this.skipHighlight = false,
  });

  final String code;
  final String language;
  final bool skipHighlight;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = widget.language.trim().isEmpty ? 'code' : widget.language.trim().toLowerCase();
    final codeStyle = TextStyle(
      fontFamily: AppTheme.fontMono,
      fontSize: 12.5,
      height: 1.6,
      color: colors.codeForeground,
    );
    return Container(
      decoration: BoxDecoration(
        color: colors.codeBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 7, 8, 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppTheme.fontMono,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: colors.codeForeground.withValues(alpha: 0.62),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: _copied ? 'Code copied' : 'Copy code',
                  child: InkWell(
                    onTap: _copy,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        child: Row(
                          key: ValueKey(_copied),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _copied ? Icons.check_rounded : Icons.content_copy_rounded,
                              size: 13.5,
                              color: _copied
                                  ? const Color(0xFF9CCB9E)
                                  : colors.codeForeground.withValues(alpha: 0.72),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _copied ? 'Copied' : 'Copy',
                              style: TextStyle(
                                fontFamily: AppTheme.fontSans,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: _copied
                                    ? const Color(0xFF9CCB9E)
                                    : colors.codeForeground.withValues(alpha: 0.78),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Text.rich(
              widget.skipHighlight
                  ? TextSpan(text: widget.code, style: codeStyle)
                  : TextSpan(
                      style: codeStyle,
                      children: _highlightSpans(
                        widget.code,
                        label,
                        codeStyle,
                        colors,
                      ),
                    ),
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }
}

const Map<String, String> _languageAliases = {
  'js': 'javascript',
  'jsx': 'javascript',
  'mjs': 'javascript',
  'ts': 'typescript',
  'tsx': 'typescript',
  'py': 'python',
  'python3': 'python',
  'sh': 'bash',
  'zsh': 'bash',
  'console': 'bash',
  'shell': 'bash',
  'ps1': 'powershell',
  'pwsh': 'powershell',
  'yml': 'yaml',
  'md': 'markdown',
  'html': 'xml',
  'htm': 'xml',
  'svg': 'xml',
  'xhtml': 'xml',
  'c++': 'cpp',
  'cc': 'cpp',
  'h': 'cpp',
  'hpp': 'cpp',
  'kt': 'kotlin',
  'kts': 'kotlin',
  'rs': 'rust',
  'rb': 'ruby',
  'cs': 'csharp',
  'c#': 'csharp',
  'txt': 'plaintext',
  'text': 'plaintext',
  'jsonc': 'json',
  'golang': 'go',
  'docker': 'dockerfile',
  'objc': 'objectivec',
  'objective-c': 'objectivec',
  'hs': 'haskell',
  'ex': 'elixir',
  'exs': 'elixir',
  'tex': 'latex',
  'proto': 'protobuf',
  'gql': 'graphql',
  'scss': 'scss',
  'sass': 'scss',
  'less': 'less',
  'ini': 'ini',
  'toml': 'ini',
};

const Set<String> _knownLanguages = {
  'bash', 'c', 'cpp', 'csharp', 'css', 'dart', 'diff', 'dockerfile', 'go',
  'java', 'javascript', 'json', 'kotlin', 'markdown', 'plaintext', 'python',
  'rust', 'shell', 'sql', 'swift', 'typescript', 'xml', 'yaml', 'php',
  'ruby', 'perl', 'r', 'scala', 'lua', 'makefile', 'nginx', 'powershell',
  'ini', 'http', 'less', 'scss', 'graphql', 'protobuf', 'wasm', 'haskell',
  'elixir', 'erlang', 'clojure', 'groovy', 'latex', 'matlab', 'objectivec',
  'd', 'elm', 'fortran', 'fsharp', 'lisp', 'ocaml', 'prolog', 'scheme',
  'smalltalk', 'vim', 'x86asm', 'avrasm', 'awk', 'vbnet', 'vbscript', '1c',
};

String? _resolveLanguage(String raw) {
  final normalized = raw.trim().toLowerCase();
  if (normalized.isEmpty) return null;
  final mapped = _languageAliases[normalized] ?? normalized;
  return _knownLanguages.contains(mapped) ? mapped : null;
}

Color _tokenColor(String? className, AppColors c) {
  if (className == null || className.isEmpty) return c.codeForeground;
  final base = className.split(RegExp(r'[.\s]')).first;
  switch (base) {
    case 'comment':
    case 'quote':
    case 'doctag':
      return const Color(0xFF9A9186);
    case 'keyword':
    case 'selector-tag':
    case 'literal':
    case 'section':
    case 'link':
    case 'name':
    case 'tag':
    case 'deletion':
    case 'subst':
      return const Color(0xFFE89272);
    case 'string':
    case 'regexp':
    case 'addition':
    case 'attribute':
    case 'meta':
    case 'attr':
    case 'selector-attr':
    case 'selector-pseudo':
    case 'template-tag':
      return const Color(0xFFA9C48E);
    case 'number':
    case 'symbol':
    case 'bullet':
    case 'variable':
    case 'template-variable':
    case 'built_in':
    case 'builtin-name':
    case 'type':
    case 'class':
    case 'params':
      return const Color(0xFFE5B96F);
    case 'title':
    case 'function':
    case 'property':
    case 'selector-id':
    case 'selector-class':
      return const Color(0xFF93B8DD);
    default:
      return c.codeForeground;
  }
}

List<InlineSpan> _highlightSpans(
  String code,
  String language,
  TextStyle baseStyle,
  AppColors colors,
) {
  final resolved = _resolveLanguage(language);
  if (resolved == null || resolved == 'plaintext') {
    return [TextSpan(text: code, style: baseStyle)];
  }
  try {
    final result = hl.highlight.parse(code, language: resolved);
    final nodes = result.nodes;
    if (nodes == null || nodes.isEmpty) {
      return [TextSpan(text: code, style: baseStyle)];
    }
    final spans = <InlineSpan>[];
    void visit(hl.Node node, TextStyle inherited) {
      final style = node.className == null
          ? inherited
          : inherited.copyWith(
              color: _tokenColor(node.className, colors),
              fontStyle: node.className == 'comment' || node.className == 'quote'
                  ? FontStyle.italic
                  : inherited.fontStyle,
            );
      if (node.value != null) {
        spans.add(TextSpan(text: node.value, style: style));
      }
      if (node.children != null) {
        for (final child in node.children!) {
          visit(child, style);
        }
      }
    }

    for (final node in nodes) {
      visit(node, baseStyle);
    }
    return spans.isEmpty ? [TextSpan(text: code, style: baseStyle)] : spans;
  } catch (_) {
    return [TextSpan(text: code, style: baseStyle)];
  }
}
