import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import 'chat_bubble.dart';

class AiConsultantSheet extends StatefulWidget {
  const AiConsultantSheet({
    super.key,
    this.initialPrompt,
  });

  final String? initialPrompt;

  @override
  State<AiConsultantSheet> createState() => _AiConsultantSheetState();
}

class _AiConsultantSheetState extends State<AiConsultantSheet> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _lastRenderedCount = 0;
  bool _lastLoadingState = false;

  @override
  void initState() {
    super.initState();
    _messageController.text = widget.initialPrompt ?? '';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().initializeChat();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Consumer2<ChatProvider, TransactionProvider>(
          builder: (context, chat, transactions, _) {
            final summary = transactions.summary;
            final mode = chat.modeFor(summary);
            final palette = _paletteFor(mode);
            final chips = chat.buildContextChips(summary);

            if (chat.messages.length != _lastRenderedCount ||
                chat.isLoading != _lastLoadingState) {
              _lastRenderedCount = chat.messages.length;
              _lastLoadingState = chat.isLoading;
              _scrollToBottom();
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.84,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [palette.primary, palette.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(palette.icon, color: Colors.white),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  chat.modeTitleFor(summary),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (chat.messages.length > 1)
                                IconButton(
                                  onPressed: chat.isLoading
                                      ? null
                                      : () => _showClearDialog(context),
                                  tooltip: 'Clear chat history',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.white,
                                  ),
                                ),
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            chat.modeSubtitleFor(summary),
                            style: const TextStyle(
                              color: Colors.white,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: chips
                                .map(
                                  (chip) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.22),
                                      ),
                                    ),
                                    child: Text(
                                      chip,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (chat.error.isNotEmpty ||
                      chat.isRecording ||
                      chat.isVoiceConnecting)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _StatusBanner(
                        text: chat.error.isNotEmpty ? chat.error : chat.voiceStatus,
                        isError: chat.error.isNotEmpty,
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      itemCount: chat.messages.length + (chat.isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == chat.messages.length && chat.isLoading) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return ChatBubble(message: chat.messages[index]);
                      },
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      MediaQuery.of(context).padding.bottom + 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, -8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: chips
                              .take(3)
                              .map(
                                (chip) => ActionChip(
                                  label: Text(chip),
                                  onPressed: () {
                                    _messageController.text =
                                        'Help me plan around $chip.';
                                    _messageController.selection =
                                        TextSelection.collapsed(
                                      offset: _messageController.text.length,
                                    );
                                  },
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                textInputAction: TextInputAction.send,
                                enabled: !chat.isRecording,
                                minLines: 1,
                                maxLines: 4,
                                onSubmitted: (_) => _sendMessage(),
                                decoration: const InputDecoration(
                                  hintText: 'Ask your AI consultant anything...',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: chat.isLoading ? null : _sendMessage,
                              icon: const Icon(Icons.send_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      return;
    }

    final summary = context.read<TransactionProvider>().summary;
    context.read<ChatProvider>().sendMessage(
          text,
          financialSummary: summary,
        );
    _messageController.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  _ConsultantPalette _paletteFor(ConsultantMode mode) {
    return switch (mode) {
      ConsultantMode.saving => const _ConsultantPalette(
        primary: Color(0xFF0F766E),
        secondary: Color(0xFF10B981),
        icon: Icons.rocket_launch_rounded,
      ),
      ConsultantMode.debtRecovery => const _ConsultantPalette(
        primary: Color(0xFF9A3412),
        secondary: Color(0xFFF97316),
        icon: Icons.shield_rounded,
      ),
      ConsultantMode.balanced => const _ConsultantPalette(
        primary: AppTheme.primaryColor,
        secondary: Color(0xFF60A5FA),
        icon: Icons.psychology_alt_rounded,
      ),
    };
  }

  void _showClearDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Chat'),
        content: const Text(
          'This will delete the conversation history. The AI will lose memory of your chat. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final chatProvider = context.read<ChatProvider>();
              await chatProvider.clearChat();
              if (!ctx.mounted) {
                return;
              }
              Navigator.pop(ctx);
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.text,
    required this.isError,
  });

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isError
            ? Colors.red.withValues(alpha: 0.08)
            : AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: isError ? Colors.red.shade700 : AppTheme.primaryColor,
        ),
      ),
    );
  }
}

class _ConsultantPalette {
  const _ConsultantPalette({
    required this.primary,
    required this.secondary,
    required this.icon,
  });

  final Color primary;
  final Color secondary;
  final IconData icon;
}
