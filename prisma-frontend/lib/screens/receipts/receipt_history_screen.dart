import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/receipt.dart';
import '../../providers/receipt_provider.dart';
import '../../theme/app_theme.dart';
import 'receipt_detail_screen.dart';

class ReceiptHistoryScreen extends StatefulWidget {
  const ReceiptHistoryScreen({super.key});

  @override
  State<ReceiptHistoryScreen> createState() => _ReceiptHistoryScreenState();
}

class _ReceiptHistoryScreenState extends State<ReceiptHistoryScreen> {
  late TextEditingController _searchController;
  String _selectedStatus = 'All';
  String _selectedCategory = 'All';
  final List<String> _statusOptions = ['All', 'Pending', 'Completed', 'Failed'];
  late final ScrollController _chipScrollController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _chipScrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReceiptProvider>().loadReceipts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _chipScrollController.dispose();
    super.dispose();
  }

  void _updateStatusFilter(String status) {
    setState(() => _selectedStatus = status);
    if (status == 'All') {
      context.read<ReceiptProvider>().filterByStatus(null);
    } else {
      final statusEnum = ReceiptStatus.values.firstWhere(
        (e) => e.name == status.toLowerCase(),
      );
      context.read<ReceiptProvider>().filterByStatus(statusEnum);
    }
  }

  void _updateCategoryFilter(String? category) {
    setState(() => _selectedCategory = category ?? 'All');
    context.read<ReceiptProvider>().filterByCategory(
      category != 'All' ? category : null,
    );
  }

  void _showDateRangePicker() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (!mounted) {
      return;
    }

    if (picked != null) {
      context.read<ReceiptProvider>().filterByDateRange(
        picked.start,
        picked.end,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt History')),
      body: Consumer<ReceiptProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              _buildStatisticsBar(provider),

              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search receipts...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (query) =>
                      provider.searchReceipts(query.isEmpty ? '' : query),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        Scrollbar(
                          controller: _chipScrollController,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            controller: _chipScrollController,
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ..._statusOptions.map((status) {
                                  final isSelected = _selectedStatus == status;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: FilterChip(
                                      label: Text(status),
                                      selected: isSelected,
                                      onSelected: (_) =>
                                          _updateStatusFilter(status),
                                      backgroundColor: AppTheme.card,
                                      selectedColor: AppTheme.accent
                                          .withValues(alpha: 0.15),
                                      side: BorderSide(
                                        color: isSelected
                                            ? AppTheme.accent
                                            : Colors.white.withValues(alpha: 0.08),
                                      ),
                                      labelStyle: TextStyle(
                                        color: isSelected
                                            ? AppTheme.accent
                                            : AppTheme.textSecondary,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  );
                                }),
                                if (provider.searchQuery.isNotEmpty ||
                                    provider.statusFilter != null ||
                                    provider.categoryFilter != null)
                                  ActionChip(
                                    label: const Text('Clear Filters'),
                                    backgroundColor: AppTheme.error.withValues(
                                      alpha: 0.15,
                                    ),
                                    side: BorderSide(
                                      color: AppTheme.error.withValues(alpha: 0.4),
                                    ),
                                    labelStyle: const TextStyle(
                                      color: AppTheme.error,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _selectedStatus = 'All';
                                        _selectedCategory = 'All';
                                      });
                                      provider.clearFilters();
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Container(
                              width: 20,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    AppTheme.background.withValues(alpha: 0),
                                    AppTheme.background,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _buildCategoryFilter(provider)),
                        const SizedBox(width: 8),
                        ActionChip(
                          label: const Text('Date Range'),
                          avatar: const Icon(Icons.calendar_today, size: 18),
                          onPressed: _showDateRangePicker,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              Expanded(
                child: provider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : provider.filteredReceipts.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 64,
                              color: AppTheme.textSecondary,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No receipts found',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12.0),
                        itemCount: provider.filteredReceipts.length,
                        itemBuilder: (context, index) {
                          final receipt = provider.filteredReceipts[index];
                          return _buildReceiptCard(context, receipt);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatisticsBar(ReceiptProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: const BoxDecoration(gradient: AppTheme.accentGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SPENDING SUMMARY',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatItem(
                'Total',
                'RM${provider.totalSpent.toStringAsFixed(2)}',
                Colors.white,
              ),
              _buildStatItem(
                'Receipts',
                '${provider.totalReceipts}',
                Colors.white70,
              ),
              _buildStatItem(
                'Completed',
                '${provider.completedReceipts}',
                Colors.white70,
              ),
              _buildStatItem(
                'Pending',
                '${provider.pendingReceipts}',
                Colors.white70,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter(ReceiptProvider provider) {
    final categories = provider.getCategories();
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      alignment: Alignment.center,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          dropdownColor: AppTheme.surface,
          items: [
            const DropdownMenuItem(value: 'All', child: Text('All Categories')),
            ...categories.map(
              (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
            ),
          ],
          onChanged: _updateCategoryFilter,
          icon: const Icon(Icons.arrow_drop_down, size: 20),
          style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
          isExpanded: false,
          isDense: true,
        ),
      ),
    );
  }



  Widget _buildReceiptCard(BuildContext context, Receipt receipt) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReceiptDetailScreen(receipt: receipt),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12.0),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _getCategoryColor(receipt.category).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _getCategoryColor(receipt.category).withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  _getCategoryIcon(receipt.category),
                  color: _getCategoryColor(receipt.category),
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      receipt.description,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    _buildProviderLogo(receipt.id),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          receipt.category,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                        _buildStatusBadge(receipt.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(receipt.dateTime),
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Text(
                  'RM${receipt.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.accent,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.arrow_forward_ios,
                color: AppTheme.textSecondary,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProviderLogo(String id) {
    int val = id.hashCode % 4;
    String domain;
    String name;

    switch (val) {
      case 0:
        domain = 'touchngo.com.my';
        name = 'Touch n Go eWallet';
        break;
      case 1:
        domain = 'cimbclicks.com.my';
        name = 'CIMB Bank';
        break;
      case 2:
        domain = 'maybank2u.com.my';
        name = 'Maybank';
        break;
      default:
        domain = 'gxbank.my';
        name = 'GX Bank';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.network(
              'https://t2.gstatic.com/faviconV2?client=SOCIAL&type=FAVICON&fallback_opts=TYPE,SIZE,URL&url=http://$domain&size=64',
              width: 16,
              height: 16,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.receipt,
                size: 16,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            name,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(ReceiptStatus status) {
    final colors = {
      ReceiptStatus.completed: AppTheme.positive,
      ReceiptStatus.pending: AppTheme.warning,
      ReceiptStatus.failed: AppTheme.error,
      ReceiptStatus.cancelled: AppTheme.textSecondary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors[status]?.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colors[status]!.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          color: colors[status],
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    const colors = {
      'Food': Colors.orange,
      'Transport': Colors.blue,
      'Shopping': Colors.pink,
      'Healthcare': Colors.red,
      'Utilities': Colors.green,
      'Entertainment': Colors.purple,
      'Education': Colors.indigo,
    };
    return colors[category] ?? Colors.grey;
  }

  IconData _getCategoryIcon(String category) {
    const icons = {
      'Food': Icons.restaurant,
      'Transport': Icons.directions_car,
      'Shopping': Icons.shopping_bag,
      'Healthcare': Icons.local_hospital,
      'Utilities': Icons.power,
      'Entertainment': Icons.movie,
      'Education': Icons.school,
    };
    return icons[category] ?? Icons.receipt_long;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }
}
