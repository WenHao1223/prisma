import 'package:flutter/material.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Insights', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Feature 1: Community Heatmap
            _SectionHeader(
              title: 'Community Insights',
              action: TextButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const DataTransparencyScreen())),
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Data Privacy'),
              ),
            ),
            const SizedBox(height: 8),
            _InfoBanner(text: 'Food & Beverage vs. Savings Rate among 20-year-olds in Penang'),
            const SizedBox(height: 12),
            const _HeatmapGrid(),
            const SizedBox(height: 24),

            // Feature 2: Merchant Partnerships
            const _SectionHeader(title: 'Merchant Partnerships'),
            const SizedBox(height: 12),
            const _MerchantList(),
            const SizedBox(height: 12),
            _DemoButton(onTap: () => _showMerchantDemo(context)),
            const SizedBox(height: 24),

            // Feature 3: Tiered AI Subscription
            _SubscriptionBanner(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SubscriptionComparisonScreen())),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showMerchantDemo(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lightbulb, color: Colors.amber),
            SizedBox(width: 8),
            Text('Smart Suggestion'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('You are planning to spend RM 30 on casual dining.'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withAlpha(80)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.fastfood, color: Colors.red),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Switch to KFC and use your points — pay only RM 22. Save 26%!',
                      style: TextStyle(fontWeight: FontWeight.w500, color: Colors.green),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Dismiss')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text('Apply Switch'),
          ),
        ],
      ),
    );
  }
}

// ── Shared small widgets ──────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  const _SectionHeader({required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        ?action,
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String text;
  const _InfoBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

// ── Feature 1: Heatmap ────────────────────────────────────────────────────────

class _HeatmapGrid extends StatelessWidget {
  const _HeatmapGrid();

  @override
  Widget build(BuildContext context) {
    const categories = ['Food & Bev', 'Transport', 'Entertainment', 'Housing', 'Shopping', 'Others'];
    const savingRates = ['0-10%', '10-20%', '20-30%', '30-40%', '>40%'];

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(50),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 90),
              ...savingRates.map((r) => Expanded(
                    child: Text(r,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 9,
                            color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  )),
            ],
          ),
          const SizedBox(height: 8),
          ...categories.asMap().entries.map((e) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: Text(e.value,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                  ),
                  ...List.generate(5, (si) {
                    final intensity = ((e.key * 13 + si * 17) % 100) / 100.0;
                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 22,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withAlpha((intensity * 255).toInt().clamp(20, 255)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Feature 2: Merchant Partnerships ─────────────────────────────────────────

class _MerchantList extends StatelessWidget {
  const _MerchantList();

  static const _merchants = [
    {'name': 'Watsons', 'icon': Icons.health_and_safety, 'color': Colors.teal},
    {'name': 'Guardian', 'icon': Icons.local_pharmacy, 'color': Colors.orange},
    {'name': 'KFC', 'icon': Icons.fastfood, 'color': Colors.red},
    {'name': 'Grab', 'icon': Icons.local_taxi, 'color': Colors.green},
    {'name': 'McDonald\'s', 'icon': Icons.lunch_dining, 'color': Colors.yellow},
    {'name': 'Aeon', 'icon': Icons.shopping_cart, 'color': Colors.blue},
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _merchants.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final m = _merchants[i];
          final color = m['color'] as Color;
          return Container(
            width: 84,
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withAlpha(60)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(m['icon'] as IconData, color: color, size: 30),
                const SizedBox(height: 6),
                Text(m['name'] as String,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DemoButton extends StatelessWidget {
  final VoidCallback onTap;
  const _DemoButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.compare_arrows,
                color: Theme.of(context).colorScheme.onSecondaryContainer),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Smart Switch Demo',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSecondaryContainer)),
                  Text('See how partner alternatives save you money.',
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer
                              .withAlpha(180))),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: Theme.of(context).colorScheme.onSecondaryContainer),
          ],
        ),
      ),
    );
  }
}

// ── Feature 3: Subscription Banner ───────────────────────────────────────────

class _SubscriptionBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _SubscriptionBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade700, Colors.deepPurple.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.purple.withAlpha(80), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.amber, size: 28),
              SizedBox(width: 8),
              Text('AI Pro Consultant',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Join 5,000 students using AI Pro to save RM200/month 🚀',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple.shade900,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: const Text('Compare Plans', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ── Data Transparency Screen (feat1 sub-screen) ───────────────────────────────

class DataTransparencyScreen extends StatefulWidget {
  const DataTransparencyScreen({super.key});

  @override
  State<DataTransparencyScreen> createState() => _DataTransparencyScreenState();
}

class _DataTransparencyScreenState extends State<DataTransparencyScreen> {
  bool _optedIn = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Transparency')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.shield, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            Text('Your Data, Your Control.',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text(
                'To generate community insights, we securely process aggregated spending data. We guarantee:',
                style: TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            ...[
              'Personally Identifiable Information is NEVER shared.',
              'Transaction amounts are grouped into wide bands.',
              'Location data is restricted to city-level only.',
            ].map((t) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t, style: const TextStyle(fontSize: 15))),
                    ],
                  ),
                )),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange),
              ),
              child: const Row(
                children: [
                  Icon(Icons.volunteer_activism, color: Colors.orange, size: 40),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Opt-in Reward',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 4),
                        Text(
                            'Share your anonymized trends to earn a 0.1% extra interest booster on your linked savings.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SwitchListTile(
              title: const Text('Participate in Community Trends',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('I agree to share fully anonymized categories and amounts.'),
              value: _optedIn,
              activeTrackColor: Colors.orange.withAlpha(80),
              activeThumbColor: Colors.orange,
              onChanged: (val) {
                setState(() => _optedIn = val);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(val ? 'Opted-In ✓' : 'Opted-Out')));
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ── Subscription Comparison Screen (feat3 sub-screen) ────────────────────────

class SubscriptionComparisonScreen extends StatelessWidget {
  const SubscriptionComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Your Plan'), elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Upgrade Your Finances',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          const Text('Join 5,000 students using AI Pro to save RM200/month 🚀',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey)),
          const SizedBox(height: 32),
          _PlanCard(
            title: 'Free Tier',
            price: 'RM 0',
            subtitle: 'Start tracking effortlessly',
            isPremium: false,
            features: const [
              'Basic transaction tracking',
              'Weekly summary reports',
              'Standard budget categories',
            ],
          ),
          const SizedBox(height: 20),
          _PlanCard(
            title: 'Premium Tier — The Consultant',
            price: 'RM 14.90/mo',
            subtitle: 'Proactive AI wealth management',
            isPremium: true,
            features: const [
              'Real-time Intervention: AI stops you before overspending',
              'Advanced Goal Planning with multi-year investment forecasting',
              'Priority smart-saving switch offers',
              'Direct integration with investment portfolios',
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title, price, subtitle;
  final bool isPremium;
  final List<String> features;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.subtitle,
    required this.isPremium,
    required this.features,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isPremium ? Colors.deepPurple.shade50 : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isPremium ? Colors.deepPurple : Theme.of(context).colorScheme.outlineVariant,
          width: isPremium ? 2 : 1,
        ),
        boxShadow: isPremium
            ? [BoxShadow(color: Colors.deepPurple.withAlpha(40), blurRadius: 15, offset: const Offset(0, 5))]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isPremium)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                  color: Colors.deepPurple, borderRadius: BorderRadius.circular(20)),
              child: const Text('MOST POPULAR ⭐',
                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(price,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: isPremium ? Colors.deepPurple : null)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 20),
          ...features.map((f) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check,
                        color: isPremium ? Colors.deepPurple : Colors.grey, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(f)),
                  ],
                ),
              )),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPremium ? Colors.deepPurple : Colors.grey.shade200,
                foregroundColor: isPremium ? Colors.white : Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(isPremium ? 'Upgrade to Pro' : 'Current Plan',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}
