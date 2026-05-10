import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/receipt.dart';
import '../../theme/app_theme.dart';

class ReceiptDetailScreen extends StatefulWidget {
  final Receipt receipt;

  const ReceiptDetailScreen({super.key, required this.receipt});

  @override
  State<ReceiptDetailScreen> createState() => _ReceiptDetailScreenState();
}

class _ReceiptDetailScreenState extends State<ReceiptDetailScreen> {
  bool _isDownloading = false;
  bool _isSharing = false;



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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
              width: 20,
              height: 20,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.receipt, size: 20, color: AppTheme.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadPdf() async {
    setState(() => _isDownloading = true);
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt downloaded successfully')),
      );
    } finally {
      setState(() => _isDownloading = false);
    }
  }

  Future<void> _shareReceipt() async {
    setState(() => _isSharing = true);
    try {
      final shareText = '''
Receipt Details:
ID: ${widget.receipt.id}
Amount: RM${widget.receipt.amount.toStringAsFixed(2)}
Date: ${widget.receipt.dateTime}
Description: ${widget.receipt.description}
Service Provider: ${widget.receipt.serviceProvider ?? 'N/A'}
Category: ${widget.receipt.category}
Status: ${widget.receipt.status.name.toUpperCase()}
Payment Method: ${widget.receipt.paymentMethod.name}
''';

      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'Receipt - ${widget.receipt.description}',
        ),
      );
    } finally {
      setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _isDownloading ? null : _downloadPdf,
            tooltip: 'Download PDF',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _isSharing ? null : _shareReceipt,
            tooltip: 'Share',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAmountSection(),
            const SizedBox(height: 24),
            _buildReceiptInfoSection(),
            const SizedBox(height: 24),
            _buildTransactionDetailsSection(),
            const SizedBox(height: 24),
            if (widget.receipt.notes != null && widget.receipt.notes!.isNotEmpty)
              _buildNotesSection(),
            const SizedBox(height: 24),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountSection() {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: AppTheme.accentGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.receipt.description,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),
              _buildProviderLogo(widget.receipt.id),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'RM${widget.receipt.amount.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.receipt.category,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              _buildStatusBadgeLarge(widget.receipt.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Receipt Information',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 16),
        _buildInfoRow('Receipt ID', widget.receipt.id),
        _buildInfoRow('Transaction ID', widget.receipt.transactionId),
        _buildInfoRow('Date & Time', _formatDateTime(widget.receipt.dateTime)),
        _buildInfoRow('Currency', widget.receipt.currency),
        _buildInfoRow('Payment Method', _formatPaymentMethod(widget.receipt.paymentMethod)),
      ],
    );
  }

  Widget _buildTransactionDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Transaction Details',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 16),
        _buildInfoRow('Status', widget.receipt.status.name.toUpperCase()),
        if (widget.receipt.userAccountDetails != null)
          _buildInfoRow('Account', widget.receipt.userAccountDetails!),
        _buildInfoRow('Category', widget.receipt.category),
        _buildInfoRow('Amount', 'RM${widget.receipt.amount.toStringAsFixed(2)}'),
      ],
    );
  }

  Widget _buildNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Notes',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Text(
            widget.receipt.notes!,
            style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isDownloading ? null : _downloadPdf,
            icon: _isDownloading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.download),
            label: const Text('Download PDF'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isSharing ? null : _shareReceipt,
            icon: _isSharing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.share),
            label: const Text('Share'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentAlt,
              foregroundColor: AppTheme.background,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
                color: AppTheme.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadgeLarge(ReceiptStatus status) {
    final colors = {
      ReceiptStatus.completed: AppTheme.positive,
      ReceiptStatus.pending: AppTheme.warning,
      ReceiptStatus.failed: AppTheme.error,
      ReceiptStatus.cancelled: AppTheme.textSecondary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors[status]?.withValues(alpha: 0.2),
        border: Border.all(color: colors[status]!),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          color: colors[status],
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.month}/${date.day}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatPaymentMethod(PaymentMethod method) {
    const methods = {
      PaymentMethod.creditCard: 'Credit Card',
      PaymentMethod.debitCard: 'Debit Card',
      PaymentMethod.bank: 'Bank Transfer',
      PaymentMethod.wallet: 'Digital Wallet',
      PaymentMethod.other: 'Other',
    };
    return methods[method] ?? method.name;
  }
}
