import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models/financial_summary.dart';
import '../../models/spending_feedback.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/transaction_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const List<_SimulationPreset> _presets = [
    _SimulationPreset(
      label: 'RM18 Food',
      merchant: 'Campus Bites',
      amount: 18,
      category: TransactionCategory.food,
      hint: 'Below threshold, should pass through normally.',
    ),
    _SimulationPreset(
      label: 'RM68 Shopping',
      merchant: 'Tech Avenue',
      amount: 68,
      category: TransactionCategory.shopping,
      hint: 'Triggers full-screen reflection.',
    ),
    _SimulationPreset(
      label: 'RM42 QR Pay',
      merchant: 'Late Night Mart',
      amount: 42,
      category: TransactionCategory.entertainment,
      hint: 'Tests lifestyle-spend guilt feedback.',
    ),
  ];

  int _selectedPresetIndex = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Building Signals'),
        actions: [
          Consumer<TransactionProvider>(
            builder: (context, txnProvider, _) {
              return IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => txnProvider.refresh(),
              );
            },
          ),
        ],
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, txnProvider, _) {
          if (txnProvider.isLoading && txnProvider.transactions.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final reflectionPrompt = txnProvider.reflectionPrompt;

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () => txnProvider.refresh(),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (txnProvider.goalPraiseMessage != null)
                      _buildGoalBanner(txnProvider.goalPraiseMessage!),
                    if (txnProvider.summary != null)
                      _buildBudgetSnapshot(
                        txnProvider.summary!,
                        txnProvider.budgetStreak,
                      ),
                    _buildPaymentSimulator(txnProvider),
                    if (txnProvider.emotionalFeedback != null)
                      _buildEmotionalFeedbackCard(txnProvider.emotionalFeedback!),
                    if (txnProvider.notificationMessage != null)
                      _buildInfoCard(txnProvider.notificationMessage!),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        children: [
                          const Text(
                            'Recent Transactions',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (txnProvider.summary != null)
                            Text(
                              'Budget: RM${txnProvider.summary!.monthlyBudget.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    ...txnProvider.transactions.map(
                      (txn) => TransactionCard(transaction: txn),
                    ),
                  ],
                ),
              ),
              if (reflectionPrompt != null)
                Positioned.fill(
                  child: _ReflectionOverlay(
                    prompt: reflectionPrompt,
                    onCancel: txnProvider.cancelPayment,
                    onConfirmed: txnProvider.confirmPayment,
                    isCompleting: txnProvider.isCompletingPayment,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGoalBanner(String message) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFFE0A800)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE0A800).withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.12, end: 0);
  }

  Widget _buildEmotionalFeedbackCard(EmotionalFeedback feedback) {
    final palette = _feedbackPalette(feedback.tone);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: palette,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.first.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                feedback.tone == EmotionalFeedbackTone.cold
                    ? Icons.ac_unit_rounded
                    : Icons.local_fire_department_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  feedback.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _buildStreakChip(feedback.streakCount),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            feedback.message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          if (feedback.showConfetti) ...[
            const SizedBox(height: 14),
            _buildConfettiStrip(),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.08, end: 0);
  }

  Widget _buildInfoCard(String message) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppTheme.primaryColor),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }

  Widget _buildPaymentSimulator(TransactionProvider txnProvider) {
    final selectedPreset = _presets[_selectedPresetIndex];

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.tune, color: AppTheme.primaryColor),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Moment of Reflection Simulator',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'High-value transfer or QR pay events will pause the user before money leaves.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(_presets.length, (index) {
                final preset = _presets[index];
                final selected = index == _selectedPresetIndex;
                return ChoiceChip(
                  selected: selected,
                  label: Text(preset.label),
                  onSelected: (_) =>
                      setState(() => _selectedPresetIndex = index),
                );
              }),
            ),
            const SizedBox(height: 12),
            Text(
              selectedPreset.hint,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: txnProvider.isProcessingPayment
                    ? null
                    : () => txnProvider.initiatePayment(
                        merchant: selectedPreset.merchant,
                        amount: selectedPreset.amount,
                        category: selectedPreset.category,
                      ),
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(
                  txnProvider.isProcessingPayment
                      ? 'Processing...'
                      : 'Simulate RM${selectedPreset.amount.toStringAsFixed(0)} purchase',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetSnapshot(FinancialSummary summary, int streakCount) {
    final usageRatio = (summary.monthlySpending / summary.monthlyBudget).clamp(
      0.0,
      1.2,
    );
    final remaining = summary.monthlyBudget - summary.monthlySpending;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Budget Snapshot',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const Spacer(),
              _buildStreakChip(streakCount),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'RM${summary.monthlySpending.toStringAsFixed(0)} spent of RM${summary.monthlyBudget.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: usageRatio.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: const Color(0xFFE6EBF2),
              valueColor: AlwaysStoppedAnimation<Color>(
                usageRatio > 0.85
                    ? const Color(0xFF607D8B)
                    : const Color(0xFF2E7D32),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            remaining >= 0
                ? 'RM${remaining.toStringAsFixed(0)} still available for the month.'
                : 'RM${remaining.abs().toStringAsFixed(0)} above budget already.',
            style: TextStyle(
              color: remaining >= 0
                  ? AppTheme.textSecondary
                  : AppTheme.errorColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakChip(int streakCount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Streak $streakCount',
        style: const TextStyle(
          color: Color(0xFF8D6E00),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildConfettiStrip() {
    final colors = [
      const Color(0xFFFFD54F),
      const Color(0xFF66BB6A),
      const Color(0xFFFFB300),
      const Color(0xFF81C784),
      Colors.white,
    ];

    return SizedBox(
      height: 30,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(colors.length * 2, (index) {
          final color = colors[index % colors.length];
          final size = 8.0 + (index % 3) * 4;
          return Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(index.isEven ? 999 : 2),
                ),
              )
              .animate(delay: (index * 70).ms)
              .scale(begin: const Offset(0.3, 0.3), end: const Offset(1, 1))
              .moveY(begin: -8, end: 0, duration: 420.ms);
        }),
      ),
    );
  }

  List<Color> _feedbackPalette(EmotionalFeedbackTone tone) {
    return switch (tone) {
      EmotionalFeedbackTone.cold => const [
        Color(0xFF607D8B),
        Color(0xFF263238),
      ],
      EmotionalFeedbackTone.warm => const [
        Color(0xFFE0A800),
        Color(0xFF2E7D32),
      ],
      EmotionalFeedbackTone.neutral => const [
        Color(0xFF546E7A),
        Color(0xFF1565C0),
      ],
    };
  }
}

class _ReflectionOverlay extends StatelessWidget {
  final ReflectionPrompt prompt;
  final VoidCallback onCancel;
  final Future<void> Function() onConfirmed;
  final bool isCompleting;

  const _ReflectionOverlay({
    required this.prompt,
    required this.onCancel,
    required this.onConfirmed,
    required this.isCompleting,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF07141F).withValues(alpha: 0.9),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0D1B2A),
                  Color(0xFF1B263B),
                  Color(0xFF415A77),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'AI moment of reflection',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'RM${prompt.amount.toStringAsFixed(0)} to ${prompt.merchant}',
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    prompt.message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    prompt.supportingMessage,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ReflectionSlider(
                    isBusy: isCompleting,
                    onConfirmed: onConfirmed,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: isCompleting ? null : onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Cancel Payment'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReflectionSlider extends StatefulWidget {
  final bool isBusy;
  final Future<void> Function() onConfirmed;

  const _ReflectionSlider({
    required this.isBusy,
    required this.onConfirmed,
  });

  @override
  State<_ReflectionSlider> createState() => _ReflectionSliderState();
}

class _ReflectionSliderState extends State<_ReflectionSlider> {
  double _value = 0;

  @override
  Widget build(BuildContext context) {
    final knobTravel = math.max(MediaQuery.of(context).size.width - 128, 120.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Slide only if you still want to pay',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Center(
                child: Text(
                  widget.isBusy ? 'Completing payment...' : 'Slide to confirm',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Positioned(
                left: 8 + (knobTravel * _value),
                child: GestureDetector(
                  onHorizontalDragUpdate: widget.isBusy
                      ? null
                      : (details) {
                          setState(() {
                            _value = (_value + details.delta.dx / knobTravel)
                                .clamp(0.0, 1.0);
                          });
                        },
                  onHorizontalDragEnd: widget.isBusy
                      ? null
                      : (_) async {
                          if (_value > 0.9) {
                            await widget.onConfirmed();
                          }
                          if (mounted) {
                            setState(() => _value = 0);
                          }
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Icon(
                      widget.isBusy ? Icons.hourglass_top : Icons.arrow_forward,
                      color: const Color(0xFF0D1B2A),
                    ),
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

class _SimulationPreset {
  final String label;
  final String merchant;
  final double amount;
  final TransactionCategory category;
  final String hint;

  const _SimulationPreset({
    required this.label,
    required this.merchant,
    required this.amount,
    required this.category,
    required this.hint,
  });
}
