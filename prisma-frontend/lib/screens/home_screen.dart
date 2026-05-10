import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_consultant_sheet.dart';
import 'dashboard/dashboard_screen.dart';
import 'jobs/jobs_screen.dart';
import 'notifications/notifications_screen.dart';
import 'receipts/receipt_history_screen.dart';
import 'sustainability/sustainability_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  bool _showProactiveBubble = true;

  final List<Widget> _screens = const [
    DashboardScreen(),
    NotificationsScreen(),
    ReceiptHistoryScreen(),
    JobsScreen(),
    SustainabilityScreen(),
  ];

  late final List<ScrollController> _scrollControllers;

  @override
  void initState() {
    super.initState();
    _scrollControllers = List.generate(
      _screens.length,
      (_) => ScrollController(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().initializeChat();
    });
  }

  @override
  void dispose() {
    for (final c in _scrollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<ChatProvider, TransactionProvider>(
      builder: (context, chat, transactions, _) {
        final summary = transactions.summary;
        final mode = chat.modeFor(summary);
        final hook = chat.buildProactiveHook(summary);
        final showBubble = _currentIndex == 0 && _showProactiveBubble;

        return Scaffold(
          body: Stack(
            children: [
              IndexedStack(
                index: _currentIndex,
                children: List.generate(
                  _screens.length,
                  (i) => PrimaryScrollController(
                    controller: _scrollControllers[i],
                    child: _screens[i],
                  ),
                ),
              ),
              if (showBubble)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 104,
                  child: _ProactiveSpeechBubble(
                    mode: mode,
                    message: hook,
                    onDismiss: () {
                      setState(() => _showProactiveBubble = false);
                    },
                    onOpen: () {
                      _openConsultantSheet(chat.buildSuggestedPrompt(summary));
                    },
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openConsultantSheet(),
            backgroundColor: _fabColor(mode),
            foregroundColor: Colors.white,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('AI Consultant'),
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.notifications_outlined),
                activeIcon: Icon(Icons.notifications),
                label: 'Spending',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long),
                label: 'Receipts',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.trending_up_outlined),
                activeIcon: Icon(Icons.trending_up),
                label: 'Growth',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.workspace_premium_outlined),
                activeIcon: Icon(Icons.workspace_premium),
                label: 'Subscription',
              ),
            ],
          ),
        );
      },
    );
  }

  void _openConsultantSheet([String? initialPrompt]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AiConsultantSheet(initialPrompt: initialPrompt),
    );
  }

  Color _fabColor(ConsultantMode mode) {
    return switch (mode) {
      ConsultantMode.saving => const Color(0xFF0F766E),
      ConsultantMode.debtRecovery => const Color(0xFFC2410C),
      ConsultantMode.balanced => AppTheme.primaryColor,
    };
  }
}

class _ProactiveSpeechBubble extends StatelessWidget {
  const _ProactiveSpeechBubble({
    required this.mode,
    required this.message,
    required this.onDismiss,
    required this.onOpen,
  });

  final ConsultantMode mode;
  final String message;
  final VoidCallback onDismiss;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = switch (mode) {
      ConsultantMode.saving => (
          background: const Color(0xFFE6FFFB),
          border: const Color(0xFF14B8A6),
          action: const Color(0xFF0F766E),
        ),
      ConsultantMode.debtRecovery => (
          background: const Color(0xFFFFEDD5),
          border: const Color(0xFFFB923C),
          action: const Color(0xFF9A3412),
        ),
      ConsultantMode.balanced => (
          background: const Color(0xFFEFF6FF),
          border: const Color(0xFF60A5FA),
          action: AppTheme.primaryColor,
        ),
    };

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.action.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    color: palette.action,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Your consultant is paying attention',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onOpen,
                style: TextButton.styleFrom(
                  foregroundColor: palette.action,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: const Text('Open AI Consultant'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
