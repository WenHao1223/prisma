import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:sankey_flutter/sankey_helpers.dart';
import 'package:sankey_flutter/sankey_link.dart';
import 'package:sankey_flutter/sankey_node.dart';

import '../../models/financial_summary.dart';
import '../../models/transaction.dart';
import '../../models/transaction_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/spending_analysis_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dashboard_card.dart';
import '../../widgets/insight_tile.dart';
import '../../widgets/spending_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _financialHealthReportsConsent = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, dashboard, _) {
        final summary = dashboard.summary;
        final profile = dashboard.profile;

        if (dashboard.isLoading && !dashboard.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (summary == null || profile == null) {
          return Scaffold(
            backgroundColor: AppTheme.background,
            body: Center(
              child: Text(
                dashboard.error.isNotEmpty
                    ? dashboard.error
                    : 'Dashboard data is unavailable right now.',
              ),
            ),
          );
        }

        final insights = SpendingAnalysisService.analyze(
          _toDashboardTransactions(summary.recentTransactions),
        );

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: RefreshIndicator(
            onRefresh: dashboard.refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildHeader(dashboard),
                const SizedBox(height: 20),
                _buildResilienceHero(summary, dashboard),
                const SizedBox(height: 20),
                _buildFinancialHealthConsentCard(),
                const SizedBox(height: 20),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  children: [
                    DashboardCard(
                      title: 'Debt / Income',
                      value:
                          '${(dashboard.debtToIncomeRatio * 100).toStringAsFixed(0)}%',
                      icon: Icons.balance_rounded,
                    ),
                    DashboardCard(
                      title: 'Emergency Fund',
                      value:
                          '${dashboard.emergencyFundMonths.toStringAsFixed(1)} mo',
                      icon: Icons.security_rounded,
                    ),
                    DashboardCard(
                      title: 'Budget Left',
                      value: 'RM${summary.budgetRemaining.toStringAsFixed(0)}',
                      icon: Icons.wallet_rounded,
                    ),
                    DashboardCard(
                      title: 'AI Mode',
                      value:
                          dashboard.aiStrictnessMode == 'savage'
                              ? 'Savage'
                              : 'Chill',
                      icon: Icons.tune_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildDebtFreedomCard(summary, dashboard),
                const SizedBox(height: 20),
                _buildStrictnessCard(dashboard),
                const SizedBox(height: 20),
                const Text(
                  'Expense Flow',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSectionCard(
                  child: _buildSankeyDiagram(summary.recentTransactions),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Spending Trend',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSectionCard(child: const SpendingChart()),
                const SizedBox(height: 20),
                const Text(
                  'AI Insights',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...insights.map((e) => InsightTile(insight: e)),
                const SizedBox(height: 20),
                const Text(
                  'Recent Activity',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...summary.recentTransactions.map(_transactionTile),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(DashboardProvider dashboard) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Financial Command Center',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Actionable signals, not data puke.',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
        IconButton(
          onPressed: dashboard.refresh,
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh dashboard',
        ),
      ],
    ).animate().fadeIn();
  }

  Widget _buildResilienceHero(
    FinancialSummary summary,
    DashboardProvider dashboard,
  ) {
    final score = dashboard.resilienceScore;
    final tone = score >= 75
        ? 'Stable footing'
        : score >= 50
            ? 'Needs some reinforcement'
            : 'Fragile right now';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Resilience Score',
            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$score',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 8, bottom: 10),
                child: Text(
                  '/ 100',
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$tone based on debt load and emergency fund cover.',
            style: const TextStyle(color: Colors.white, height: 1.4),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _miniStat('Debt', summary.totalDebt, Colors.red),
              const SizedBox(width: 12),
              _miniStat('Savings', summary.savings, Colors.blueAccent),
            ],
          ),
        ],
      ),
    ).animate().slideY();
  }

  Widget _buildDebtFreedomCard(
    FinancialSummary summary,
    DashboardProvider dashboard,
  ) {
    final progress = dashboard.debtFreedomProgress;
    final totalTarget = summary.totalDebt + summary.savings;
    final builtBuffer = totalTarget * progress;

    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Progress Bar toward Freedom',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Student-loan pressure eases as debt shrinks and your emergency buffer grows.',
            style: const TextStyle(color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 14,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.positive),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'RM${builtBuffer.toStringAsFixed(0)} of RM${totalTarget.toStringAsFixed(0)} freedom buffer built',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.positive,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStrictnessCard(DashboardProvider dashboard) {
    final mode = dashboard.aiStrictnessMode;

    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI Control Settings',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose how hard the AI should push when spending drifts off-plan.',
            style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment<String>(
                value: 'chill',
                icon: Icon(Icons.spa_outlined),
                label: Text('Chill'),
              ),
              ButtonSegment<String>(
                value: 'savage',
                icon: Icon(Icons.gpp_bad_outlined),
                label: Text('Savage'),
              ),
            ],
            selected: {mode},
            onSelectionChanged: dashboard.isSaving
                ? null
                : (selection) => dashboard.updateStrictnessMode(selection.first),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: mode == 'savage'
                  ? AppTheme.error.withValues(alpha: 0.08)
                  : AppTheme.primaryColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              mode == 'savage'
                  ? 'Savage: high friction on all non-essential spending with stricter, harder-to-ignore interventions.'
                  : 'Chill: friendly reminders and gentler nudges before spending decisions.',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialHealthConsentCard() {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.health_and_safety_outlined,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Financial Health Reports',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Help business partners understand aggregated spending behavior while keeping your identity private.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _financialHealthReportsConsent,
                  onChanged: (value) {
                    setState(() {
                      _financialHealthReportsConsent = value ?? false;
                    });
                  },
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'I agree to share anonymized trends about when users spend, where users overspend, and what triggers saving actions for Financial Health Reports.',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _financialHealthReportsConsent
                ? 'Sharing is on. Reports use cohort data only and exclude personal identifiers.'
                : 'Sharing is off until you tick the checkbox.',
            style: TextStyle(
              color: _financialHealthReportsConsent
                  ? AppTheme.positive
                  : AppTheme.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD9E2EC)),
      ),
      child: child,
    );
  }

  Widget _buildSankeyDiagram(List<Transaction> transactions) {
    final dashboardTransactions = _toDashboardTransactions(transactions);
    final categories = dashboardTransactions.map((t) => t.category).toSet().toList();

    final nodes = [
      SankeyNode(id: 0, label: 'Income'),
      for (int i = 0; i < categories.length; i++)
        if (categories[i] != 'Income')
          SankeyNode(id: i + 1, label: categories[i]),
    ];

    final links = dashboardTransactions
        .where((t) => t.category != 'Income')
        .map((t) {
          final targetNode = nodes.firstWhere((n) => n.label == t.category);
          return SankeyLink(
            source: nodes[0],
            target: targetNode,
            value: t.amount,
          );
        })
        .toList();

    final palette = [
      Colors.green,
      Colors.purple,
      Colors.orange,
      Colors.red,
      Colors.teal,
      Colors.amber,
      Colors.pink,
      Colors.indigo,
      Colors.cyan,
    ];
    final nodeColors = <String, Color>{};
    for (int i = 0; i < nodes.length; i++) {
      nodeColors[nodes[i].label ?? 'Unknown'] = palette[i % palette.length];
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final dataSet = SankeyDataSet(nodes: nodes, links: links);
        final sankey = generateSankeyLayout(width: width, height: 300);
        dataSet.layout(sankey);

        return SizedBox(
          width: double.infinity,
          child: SankeyDiagramWidget(
            data: dataSet,
            nodeColors: nodeColors,
            size: Size(width, 300),
            showLabels: true,
            showTexture: false,
          ),
        );
      },
    );
  }

  Widget _miniStat(String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD9E2EC)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'RM${value.toStringAsFixed(0)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _transactionTile(Transaction transaction) {
    final isIncome = transaction.type == TransactionType.income;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD9E2EC)),
      ),
      child: Row(
        children: [
          Icon(
            isIncome ? Icons.arrow_downward : Icons.arrow_upward,
            color: isIncome ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  style: const TextStyle(color: AppTheme.textPrimary),
                ),
                Text(
                  _displayCategory(transaction.category),
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'}RM${transaction.amount.toStringAsFixed(2)}',
            style: TextStyle(
              color: isIncome ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  List<_DashboardTxn> _toDashboardTransactions(List<Transaction> transactions) {
    return transactions
        .map(
          (transaction) => _DashboardTxn(
            merchant: transaction.title,
            amount: transaction.amount,
            category: transaction.type == TransactionType.income
                ? 'Income'
                : _displayCategory(transaction.category),
            timestamp: transaction.date,
          ),
        )
        .toList();
  }

  String _displayCategory(TransactionCategory category) {
    return switch (category) {
      TransactionCategory.food => 'Food',
      TransactionCategory.transport => 'Transport',
      TransactionCategory.salary => 'Income',
      TransactionCategory.shopping => 'Shopping',
      TransactionCategory.utilities => 'Utilities',
      TransactionCategory.entertainment => 'Entertainment',
      TransactionCategory.healthcare => 'Healthcare',
      TransactionCategory.education => 'Education',
      TransactionCategory.other => 'Other',
    };
  }
}

class _DashboardTxn extends TransactionModel {
  _DashboardTxn({
    required super.merchant,
    required super.amount,
    required super.category,
    required super.timestamp,
  });
}
