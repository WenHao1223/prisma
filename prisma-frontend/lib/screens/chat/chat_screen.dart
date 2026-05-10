import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/chat_bubble.dart';
import '../../theme/app_theme.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _lastRenderedCount = 0;
  bool _lastLoadingState = false;

  @override
  void initState() {
    super.initState();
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

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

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
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Consultant'),
        actions: [
          Consumer<ChatProvider>(
            builder: (context, chat, _) {
              if (chat.messages.length > 1) {
                return IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Clear chat',
                  onPressed: () => _showClearDialog(context),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Memory indicator
          Consumer<ChatProvider>(
            builder: (context, chat, _) {
              final renderedCount = chat.messages.length;
              if (renderedCount != _lastRenderedCount ||
                  chat.isLoading != _lastLoadingState) {
                _lastRenderedCount = renderedCount;
                _lastLoadingState = chat.isLoading;
                _scrollToBottom();
              }

              if (chat.hasMemory) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                  child: Row(
                    children: [
                      Icon(
                        Icons.psychology,
                        size: 16,
                        color: AppTheme.secondaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'AI remembers our conversation (${chat.messages.length ~/ 2} exchanges)',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.secondaryColor,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          Consumer<ChatProvider>(
            builder: (context, chat, _) {
              if (chat.error.isEmpty && chat.voiceStatus.isEmpty) {
                return const SizedBox.shrink();
              }

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                color: chat.error.isEmpty
                    ? AppTheme.primaryColor.withValues(alpha: 0.08)
                    : Colors.red.withValues(alpha: 0.08),
                child: Text(
                  chat.error.isNotEmpty ? chat.error : chat.voiceStatus,
                  style: TextStyle(
                    fontSize: 12,
                    color: chat.error.isNotEmpty
                        ? Colors.red.shade700
                        : AppTheme.primaryColor,
                  ),
                ),
              );
            },
          ),
          // Messages list
          Expanded(
            child: Consumer<ChatProvider>(
              builder: (context, chat, _) {
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: chat.messages.length + (chat.isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == chat.messages.length && chat.isLoading) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                      );
                    }
                    return ChatBubble(message: chat.messages[index]);
                  },
                );
              },
            ),
          ),
          // Input area
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
              ),
            ),
            padding: EdgeInsets.only(
              left: 16,
              right: 8,
              top: 8,
              bottom: MediaQuery.of(context).padding.bottom + 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    textInputAction: TextInputAction.send,
                    enabled: !context.watch<ChatProvider>().isRecording,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                Consumer<ChatProvider>(
                  builder: (context, chat, _) {
                    final isBusy = chat.isLoading || chat.isVoiceConnecting;
                    return IconButton(
                      onPressed: isBusy ? null : _sendMessage,
                      icon: Icon(
                        Icons.send_rounded,
                        color: isBusy
                            ? Colors.grey
                            : AppTheme.primaryColor,
                      ),
                    );
                  },
                ),
                Consumer<ChatProvider>(
                  builder: (context, chat, _) {
                    return IconButton(
                      onPressed: chat.isLoading || chat.isVoiceConnecting
                          ? null
                          : () async {
                              if (chat.isRecording) {
                                await chat.stopVoiceCapture();
                                return;
                              }
                              await chat.startVoiceCapture();
                            },
                      tooltip: chat.isRecording
                          ? 'Stop voice message'
                          : 'Start voice message',
                      icon: Icon(
                        chat.isRecording ? Icons.stop_circle : Icons.mic,
                        color: chat.isRecording
                            ? Colors.redAccent
                            : AppTheme.secondaryColor,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showClearDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Chat'),
        content: const Text(
          'This will delete the conversation history. '
          'The AI will lose memory of our chat. Continue?',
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
