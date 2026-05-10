import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class MarkdownMessage extends StatelessWidget {
  const MarkdownMessage({
    super.key,
    required this.content,
    required this.textColor,
  });

  final String content;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(content);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks) ...[
          block.build(textColor),
          const SizedBox(height: 8),
        ],
      ]..removeLast(),
    );
  }

  List<_MarkdownBlock> _parseBlocks(String raw) {
    final lines = raw.replaceAll('\r\n', '\n').split('\n');
    final blocks = <_MarkdownBlock>[];
    var paragraphBuffer = <String>[];
    var bulletBuffer = <String>[];
    var orderedBuffer = <String>[];

    void flushParagraph() {
      if (paragraphBuffer.isNotEmpty) {
        blocks.add(_ParagraphBlock(paragraphBuffer.join(' ').trim()));
        paragraphBuffer = <String>[];
      }
    }

    void flushBullets() {
      if (bulletBuffer.isNotEmpty) {
        blocks.add(_BulletListBlock(List<String>.from(bulletBuffer)));
        bulletBuffer = <String>[];
      }
    }

    void flushOrdered() {
      if (orderedBuffer.isNotEmpty) {
        blocks.add(_OrderedListBlock(List<String>.from(orderedBuffer)));
        orderedBuffer = <String>[];
      }
    }

    for (final originalLine in lines) {
      final line = originalLine.trimRight();
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        flushParagraph();
        flushBullets();
        flushOrdered();
        continue;
      }

      if (trimmed.startsWith('```')) {
        flushParagraph();
        flushBullets();
        flushOrdered();
        blocks.add(_CodeBlock(line.replaceFirst('```', '').trim()));
        continue;
      }

      final orderedMatch = RegExp(r'^\d+\.\s+').firstMatch(trimmed);
      if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        flushParagraph();
        flushOrdered();
        bulletBuffer.add(trimmed.substring(2).trim());
        continue;
      }
      if (orderedMatch != null) {
        flushParagraph();
        flushBullets();
        orderedBuffer.add(trimmed.substring(orderedMatch.group(0)!.length));
        continue;
      }

      if (trimmed.startsWith('### ')) {
        flushParagraph();
        flushBullets();
        flushOrdered();
        blocks.add(_HeadingBlock(trimmed.substring(4), 3));
        continue;
      }
      if (trimmed.startsWith('## ')) {
        flushParagraph();
        flushBullets();
        flushOrdered();
        blocks.add(_HeadingBlock(trimmed.substring(3), 2));
        continue;
      }
      if (trimmed.startsWith('# ')) {
        flushParagraph();
        flushBullets();
        flushOrdered();
        blocks.add(_HeadingBlock(trimmed.substring(2), 1));
        continue;
      }
      if (trimmed.startsWith('> ')) {
        flushParagraph();
        flushBullets();
        flushOrdered();
        blocks.add(_QuoteBlock(trimmed.substring(2)));
        continue;
      }

      paragraphBuffer.add(trimmed);
    }

    flushParagraph();
    flushBullets();
    flushOrdered();

    return blocks.isEmpty ? <_MarkdownBlock>[_ParagraphBlock(raw.trim())] : blocks;
  }
}

abstract class _MarkdownBlock {
  Widget build(Color textColor);
}

class _ParagraphBlock extends _MarkdownBlock {
  _ParagraphBlock(this.text);

  final String text;

  @override
  Widget build(Color textColor) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 15,
          color: textColor,
          height: 1.55,
        ),
        children: _buildInlineSpans(text, textColor),
      ),
    );
  }
}

class _HeadingBlock extends _MarkdownBlock {
  _HeadingBlock(this.text, this.level);

  final String text;
  final int level;

  @override
  Widget build(Color textColor) {
    final size = switch (level) {
      1 => 18.0,
      2 => 16.5,
      _ => 15.5,
    };
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: textColor,
          height: 1.4,
        ),
        children: _buildInlineSpans(text, textColor, boldByDefault: true),
      ),
    );
  }
}

class _BulletListBlock extends _MarkdownBlock {
  _BulletListBlock(this.items);

  final List<String> items;

  @override
  Widget build(Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: textColor.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 15,
                          color: textColor,
                          height: 1.5,
                        ),
                        children: _buildInlineSpans(item, textColor),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _OrderedListBlock extends _MarkdownBlock {
  _OrderedListBlock(this.items);

  final List<String> items;

  @override
  Widget build(Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 20,
                  child: Text(
                    '${i + 1}.',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 15,
                        color: textColor,
                        height: 1.5,
                      ),
                      children: _buildInlineSpans(items[i], textColor),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _QuoteBlock extends _MarkdownBlock {
  _QuoteBlock(this.text);

  final String text;

  @override
  Widget build(Color textColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: textColor.withValues(alpha: 0.45),
            width: 3,
          ),
        ),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            fontSize: 14,
            color: textColor.withValues(alpha: 0.92),
            height: 1.5,
            fontStyle: FontStyle.italic,
          ),
          children: _buildInlineSpans(text, textColor),
        ),
      ),
    );
  }
}

class _CodeBlock extends _MarkdownBlock {
  _CodeBlock(this.text);

  final String text;

  @override
  Widget build(Color textColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text.isEmpty ? 'code' : text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          color: textColor,
          height: 1.4,
        ),
      ),
    );
  }
}

List<InlineSpan> _buildInlineSpans(
  String text,
  Color textColor, {
  bool boldByDefault = false,
}) {
  final spans = <InlineSpan>[];
  final pattern = RegExp(r'(\*\*.*?\*\*|`.*?`)');
  var current = 0;

  for (final match in pattern.allMatches(text)) {
    if (match.start > current) {
      spans.add(
        TextSpan(
          text: text.substring(current, match.start),
          style: TextStyle(fontWeight: boldByDefault ? FontWeight.w700 : null),
        ),
      );
    }

    final token = match.group(0)!;
    if (token.startsWith('**')) {
      spans.add(
        TextSpan(
          text: token.substring(2, token.length - 2),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
    } else {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              token.substring(1, token.length - 1),
              style: TextStyle(
                fontSize: 13,
                color: textColor == Colors.white ? Colors.white : AppTheme.primaryColor,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }
    current = match.end;
  }

  if (current < text.length) {
    spans.add(
      TextSpan(
        text: text.substring(current),
        style: TextStyle(fontWeight: boldByDefault ? FontWeight.w700 : null),
      ),
    );
  }

  return spans;
}
