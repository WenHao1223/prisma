import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class SustainabilityScreen extends StatefulWidget {
  const SustainabilityScreen({super.key});

  @override
  State<SustainabilityScreen> createState() => _SustainabilityScreenState();
}

class _SustainabilityScreenState extends State<SustainabilityScreen> {
  bool _trendSharingEnabled = true;
  String _selectedPlan = 'premium';

  static const _heatmapRows = [
    _HeatmapRow('Food & Beverage', [0.86, 0.74, 0.68, 0.91], 'RM22 avg/day'),
    _HeatmapRow('Transport', [0.42, 0.48, 0.59, 0.52], '8.5 rides/week'),
    _HeatmapRow('Shopping', [0.28, 0.63, 0.77, 0.70], 'Peak Fri-Sun'),
    _HeatmapRow('Savings Rate', [0.61, 0.54, 0.46, 0.39], '12.8% median'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _buildIntroPanel(),
          const SizedBox(height: 14),
          _buildBusinessDashboard(),
          const SizedBox(height: 14),
          _buildDataTransparency(),
          const SizedBox(height: 14),
          _buildMerchantBridge(),
          const SizedBox(height: 14),
          _buildSubscriptionComparison(),
          const SizedBox(height: 14),
          _buildSummaryTable(),
        ],
      ),
    );
  }

  Widget _buildIntroPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Subscription & Partner Benefits',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Choose data sharing rewards, merchant-funded savings nudges, and AI tiers from one place.',
            style: TextStyle(color: Colors.white, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessDashboard() {
    return _SectionCard(
      title: 'B2B Financial Health Dashboard',
      icon: Icons.business_center_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aggregated Gen Z cohort: 20-year-olds in Penang',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: const [
              Expanded(
                child: _MetricTile(
                  label: 'Sample size',
                  value: '18.4k',
                  icon: Icons.groups_outlined,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Anonymity floor',
                  value: '500+',
                  icon: Icons.verified_user_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildHeatmap(),
          const SizedBox(height: 14),
          _buildInsightCallout(
            icon: Icons.insights,
            title: 'B2B insight',
            body:
                'Food spend spikes after 8pm, while savings actions rise after goal reminders on Monday mornings.',
            color: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildHeatmap() {
    const columns = ['Mon', 'Wed', 'Fri', 'Sun'];

    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 122),
            ...columns.map(
              (day) => Expanded(
                child: Text(
                  day,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ..._heatmapRows.map((row) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 122,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        row.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                ...row.values.map(
                  (value) => Expanded(
                    child: Container(
                      height: 38,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          const Color(0xFFE0F2FE),
                          const Color(0xFF0369A1),
                          value,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDataTransparency() {
    return _SectionCard(
      title: 'Data Transparency',
      icon: Icons.privacy_tip_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _trendSharingEnabled
                  ? AppTheme.positive.withValues(alpha: 0.10)
                  : AppTheme.warning.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  _trendSharingEnabled
                      ? Icons.check_circle_outline
                      : Icons.visibility_off_outlined,
                  color: _trendSharingEnabled
                      ? AppTheme.positive
                      : AppTheme.warning,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _trendSharingEnabled
                        ? 'Sharing anonymized trends earns +0.1% bonus interest.'
                        : 'Trend sharing is off. Your data stays out of cohort reports.',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Switch(
                  value: _trendSharingEnabled,
                  onChanged: (value) =>
                      setState(() => _trendSharingEnabled = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _DataLine(
            label: 'Shared',
            value: 'Category totals, time bands, city-level area',
            icon: Icons.done,
            color: AppTheme.positive,
          ),
          const _DataLine(
            label: 'Never shared',
            value: 'Name, phone, account number, exact merchant receipts',
            icon: Icons.close,
            color: AppTheme.error,
          ),
          const _DataLine(
            label: 'Privacy rule',
            value: 'Only cohorts above 500 users are included',
            icon: Icons.lock_outline,
            color: AppTheme.primaryColor,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openDataTransparencyScreen,
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Review anonymized data'),
            ),
          ),
        ],
      ),
    );
  }

  void _openDataTransparencyScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => DataTransparencyScreen(
          sharingEnabled: _trendSharingEnabled,
          onSharingChanged: (value) {
            setState(() => _trendSharingEnabled = value);
          },
        ),
      ),
    );
  }

  Widget _buildMerchantBridge() {
    return _SectionCard(
      title: 'Merchant Partnerships',
      icon: Icons.storefront_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Partner merchants fund cheaper alternatives when the app detects a risky purchase moment.',
            style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _MerchantChip(name: 'Watsons', icon: Icons.local_pharmacy),
              _MerchantChip(name: 'Guardian', icon: Icons.health_and_safety),
              _MerchantChip(name: 'KFC', icon: Icons.fastfood),
              _MerchantChip(name: 'Tealive', icon: Icons.local_cafe),
              _MerchantChip(name: 'KopiNext', icon: Icons.restaurant),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _qrBlock(),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'QR payment detected',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Campus Bowl wants RM30. Your food budget is tight.',
                            style: TextStyle(
                              color: Colors.white70,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.positive.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.savings_outlined,
                              color: AppTheme.positive,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Wait! Use your GXBank card at KopiNext next door for 15% off.',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Switch to a similar RM21 meal nearby and save RM9 for your laptop fund.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {},
                              child: const Text('Pay RM30'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _showMerchantDemo,
                              child: const Text('Demo nudge'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildInsightCallout(
            icon: Icons.handshake_outlined,
            title: 'Merchant economics',
            body:
                'Partner pays only when the user accepts the cheaper substitute.',
            color: AppTheme.positive,
          ),
        ],
      ),
    );
  }

  void _showMerchantDemo() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Savings nudge'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'You are about to spend RM30 on food.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 10),
              Text(
                'KFC has a similar lunch combo for RM24 through this app. Switch merchants to save 20%, or RM6, before checkout.',
                style: TextStyle(height: 1.45),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Ignore'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Save RM6'),
            ),
          ],
        );
      },
    );
  }

  Widget _qrBlock() {
    return Container(
      width: 82,
      height: 82,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: GridView.count(
        crossAxisCount: 4,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: List.generate(16, (index) {
          final filled = index % 2 == 0 || index == 5 || index == 11;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: filled ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSubscriptionComparison() {
    return _SectionCard(
      title: 'Tiered AI Subscription',
      icon: Icons.workspace_premium_outlined,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Text(
              'Join 5,000 students using AI Pro to save RM200/month.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PlanCard(
                  title: 'Free',
                  price: 'RM0',
                  accent: AppTheme.textSecondary,
                  isSelected: _selectedPlan == 'free',
                  onTap: () => setState(() => _selectedPlan = 'free'),
                  features: [
                    'Basic transaction tracking',
                    'Weekly spending summary',
                    'Receipt history',
                  ],
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _PlanCard(
                  title: 'The Consultant',
                  price: 'RM9.90',
                  accent: AppTheme.primaryColor,
                  isPopular: true,
                  isSelected: _selectedPlan == 'premium',
                  onTap: () => setState(() => _selectedPlan = 'premium'),
                  features: [
                    'Real-time spend intervention',
                    'Multi-year goal forecasting',
                    'Advanced spending diagnosis',
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openSubscriptionComparisonScreen,
              icon: const Icon(Icons.compare_arrows),
              label: const Text('Open comparison'),
            ),
          ),
        ],
      ),
    );
  }

  void _openSubscriptionComparisonScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SubscriptionComparisonScreen(
          selectedPlan: _selectedPlan,
          onPlanChanged: (value) => setState(() => _selectedPlan = value),
        ),
      ),
    );
  }

  Widget _buildSummaryTable() {
    return _SectionCard(
      title: 'Sustainability Summary',
      icon: Icons.table_chart_outlined,
      child: Column(
        children: const [
          _SummaryRow(
            stream: 'Data Insights',
            userValue: 'Better products',
            businessValue: 'Stable B2B revenue',
            category: 'Data Mining',
          ),
          _SummaryRow(
            stream: 'Merchant Comm.',
            userValue: 'Daily savings',
            businessValue: 'CPA brand fees',
            category: 'Partnerships',
          ),
          _SummaryRow(
            stream: 'AI Subscription',
            userValue: 'Real-time intervention',
            businessValue: 'Monthly SaaS',
            category: 'Direct Payment',
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCallout({
    required IconData icon,
    required String title,
    required String body,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DataTransparencyScreen extends StatefulWidget {
  const DataTransparencyScreen({
    super.key,
    required this.sharingEnabled,
    required this.onSharingChanged,
  });

  final bool sharingEnabled;
  final ValueChanged<bool> onSharingChanged;

  @override
  State<DataTransparencyScreen> createState() => _DataTransparencyScreenState();
}

class _DataTransparencyScreenState extends State<DataTransparencyScreen> {
  late bool _sharingEnabled;

  @override
  void initState() {
    super.initState();
    _sharingEnabled = widget.sharingEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Transparency')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _TransparencyHero(
            sharingEnabled: _sharingEnabled,
            onChanged: _setSharingEnabled,
          ),
          const SizedBox(height: 14),
          const _SectionCard(
            title: 'Anonymized for reports',
            icon: Icons.check_circle_outline,
            child: Column(
              children: [
                _DataLine(
                  label: 'Spending time bands',
                  value: 'Morning, afternoon, evening, and late-night trends',
                  icon: Icons.schedule,
                  color: AppTheme.positive,
                ),
                _DataLine(
                  label: 'Category behavior',
                  value: 'Food, transport, shopping, health, and savings rate',
                  icon: Icons.category_outlined,
                  color: AppTheme.positive,
                ),
                _DataLine(
                  label: 'Overspend location',
                  value: 'City or campus area only, never exact store receipts',
                  icon: Icons.location_city_outlined,
                  color: AppTheme.positive,
                ),
                _DataLine(
                  label: 'Saving triggers',
                  value: 'Goal reminders, partner discounts, and AI nudges',
                  icon: Icons.savings_outlined,
                  color: AppTheme.positive,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _SectionCard(
            title: 'Never included',
            icon: Icons.no_accounts_outlined,
            child: Column(
              children: [
                _DataLine(
                  label: 'Identity',
                  value: 'Name, phone, email, account number, and device ID',
                  icon: Icons.close,
                  color: AppTheme.error,
                ),
                _DataLine(
                  label: 'Raw transaction trail',
                  value: 'Exact merchant receipts and single-user histories',
                  icon: Icons.close,
                  color: AppTheme.error,
                ),
                _DataLine(
                  label: 'Small groups',
                  value: 'Any cohort under 500 people is excluded',
                  icon: Icons.lock_outline,
                  color: AppTheme.error,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _setSharingEnabled(bool value) {
    setState(() => _sharingEnabled = value);
    widget.onSharingChanged(value);
  }
}

class SubscriptionComparisonScreen extends StatefulWidget {
  const SubscriptionComparisonScreen({
    super.key,
    required this.selectedPlan,
    required this.onPlanChanged,
  });

  final String selectedPlan;
  final ValueChanged<String> onPlanChanged;

  @override
  State<SubscriptionComparisonScreen> createState() =>
      _SubscriptionComparisonScreenState();
}

class _SubscriptionComparisonScreenState
    extends State<SubscriptionComparisonScreen> {
  late String _selectedPlan;

  @override
  void initState() {
    super.initState();
    _selectedPlan = widget.selectedPlan;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription Comparison')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.groups_outlined, color: Color(0xFF92400E)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Join 5,000 students using AI Pro to save RM200/month.',
                    style: TextStyle(
                      color: Color(0xFF92400E),
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ComparisonPlan(
            title: 'Free Tier',
            subtitle: 'Basic transaction tracking and weekly summaries.',
            price: 'RM0',
            selected: _selectedPlan == 'free',
            onTap: () => _choosePlan('free'),
            features: const [
              'Transaction tracking',
              'Receipt history',
              'Weekly spending summaries',
            ],
          ),
          const SizedBox(height: 12),
          _ComparisonPlan(
            title: 'Premium Tier: The Consultant',
            subtitle:
                'Real-time intervention before spending and multi-year investment forecasting.',
            price: 'RM9.90/mo',
            selected: _selectedPlan == 'premium',
            onTap: () => _choosePlan('premium'),
            popular: true,
            features: const [
              'AI stops you before risky purchases',
              'Advanced goal planning',
              'Multi-year investment forecasting',
              'Merchant substitution alerts',
            ],
          ),
        ],
      ),
    );
  }

  void _choosePlan(String plan) {
    setState(() => _selectedPlan = plan);
    widget.onPlanChanged(plan);
  }
}

class _TransparencyHero extends StatelessWidget {
  const _TransparencyHero({
    required this.sharingEnabled,
    required this.onChanged,
  });

  final bool sharingEnabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD9E2EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Share trends to earn 0.1% extra interest',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your consent controls whether anonymized cohort signals are included in Financial Health Reports.',
            style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            value: sharingEnabled,
            onChanged: onChanged,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Participate in trend sharing',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              sharingEnabled
                  ? 'Opted in with reward enabled'
                  : 'Opted out with no trend sharing',
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantChip extends StatelessWidget {
  const _MerchantChip({required this.name, required this.icon});

  final String name;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16, color: AppTheme.primaryColor),
      label: Text(name),
    );
  }
}

class _ComparisonPlan extends StatelessWidget {
  const _ComparisonPlan({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.selected,
    required this.onTap,
    required this.features,
    this.popular = false,
  });

  final String title;
  final String subtitle;
  final String price;
  final bool selected;
  final VoidCallback onTap;
  final List<String> features;
  final bool popular;

  @override
  Widget build(BuildContext context) {
    final accent = popular ? AppTheme.primaryColor : AppTheme.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: popular
              ? AppTheme.primaryColor.withValues(alpha: 0.08)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : const Color(0xFFD9E2EC),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (popular)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Most popular',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(subtitle, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 12),
            Text(
              price,
              style: TextStyle(
                color: accent,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            ...features.map(
              (feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check, color: accent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(feature)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD9E2EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _DataLine extends StatelessWidget {
  const _DataLine({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.accent,
    required this.features,
    required this.isSelected,
    required this.onTap,
    this.isPopular = false,
  });

  final String title;
  final String price;
  final Color accent;
  final List<String> features;
  final bool isSelected;
  final bool isPopular;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isPopular ? accent.withValues(alpha: 0.08) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected || isPopular ? accent : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isPopular)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Most popular',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            if (isPopular) const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (isSelected) Icon(Icons.check_circle, color: accent, size: 18),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              price,
              style: TextStyle(
                color: accent,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            ...features.map(
              (feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check, size: 16, color: accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        feature,
                        style: const TextStyle(fontSize: 12, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.stream,
    required this.userValue,
    required this.businessValue,
    required this.category,
  });

  final String stream;
  final String userValue;
  final String businessValue;
  final String category;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  stream,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  category,
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('User: $userValue'),
          const SizedBox(height: 2),
          Text(
            'Business: $businessValue',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _HeatmapRow {
  const _HeatmapRow(this.label, this.values, this.note);

  final String label;
  final List<double> values;
  final String note;
}
