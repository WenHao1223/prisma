import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/job_opportunity.dart';
import '../../providers/job_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/career_radar_chart.dart';
import '../../widgets/job_card.dart';
import '../../widgets/markdown_message.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  final TextEditingController _resumeController = TextEditingController();
  String? _attachedResumeName;
  String? _attachedResumeText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final summary = context.read<TransactionProvider>().summary;
      context.read<JobProvider>().fetchJobs(financialSummary: summary);
    });
  }

  @override
  void dispose() {
    _resumeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<JobProvider, TransactionProvider>(
      builder: (context, jobProvider, transactionProvider, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Career Growth'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh opportunities',
                onPressed: () => jobProvider.fetchJobs(
                  resumeText: jobProvider.resumeText,
                  financialSummary: transactionProvider.summary,
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => jobProvider.fetchJobs(
              resumeText: jobProvider.resumeText,
              financialSummary: transactionProvider.summary,
            ),
            child: ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              children: [
                _buildHeroCard(jobProvider),
                _buildResumeSection(jobProvider, transactionProvider),
                if (jobProvider.error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      jobProvider.error,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (jobProvider.hasGrowthInsight) ...[
                  _buildRadarCard(jobProvider),
                  _buildUpskillCard(jobProvider),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      const Text(
                        'Best-Fit Opportunities',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (jobProvider.hasResume)
                        Text(
                          'Mapped from your CV',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.secondaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (jobProvider.isLoading && jobProvider.jobs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  ...jobProvider.jobs.map(
                    (job) => JobCard(
                      job: job,
                      onTap: () => _showJobDetails(context, job, jobProvider),
                    ),
                  ),
                  if (jobProvider.jobs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No opportunities found right now.\nPull to refresh.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroCard(JobProvider jobProvider) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F4C81), Color(0xFF178582)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bridge income stress to income growth',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            jobProvider.hasGrowthInsight
                ? jobProvider.growthInsight!.marketSummary
                : 'Upload your CV and we will map it to higher-paying internships or freelance gigs, then show the debt relief impact.',
            style: const TextStyle(
              color: Colors.white,
              height: 1.5,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumeSection(
    JobProvider jobProvider,
    TransactionProvider transactionProvider,
  ) {
    final hasAnalysis =
        jobProvider.hasResume && jobProvider.enhancedResume != null;
    final hasAttachment =
        _attachedResumeName != null && _attachedResumeName!.isNotEmpty;
    final canAnalyze = _resumePayload().isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.radar, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Resume-to-Opportunity Mapping',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                if (jobProvider.resumeFileName != null)
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        jobProvider.resumeFileName!,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondaryColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Attach your CV directly, then add any extra highlights below if you want sharper skill matching.',
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: jobProvider.isLoading ? null : _pickResumeAttachment,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hasAttachment
                        ? AppTheme.primaryColor.withValues(alpha: 0.28)
                        : Colors.grey.shade300,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      hasAttachment
                          ? Icons.insert_drive_file_rounded
                          : Icons.upload_file_rounded,
                      size: 32,
                      color: hasAttachment
                          ? AppTheme.primaryColor
                          : Colors.grey.shade600,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      hasAttachment
                          ? _attachedResumeName!
                          : 'Tap to attach CV (PDF, DOC, DOCX, TXT)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: hasAttachment
                            ? Colors.black87
                            : Colors.grey.shade600,
                        fontWeight: hasAttachment
                            ? FontWeight.w500
                            : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasAttachment
                          ? 'Attachment ready for analysis'
                          : 'We will use the file plus any notes you add below.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (hasAttachment) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _attachedResumeName = null;
                            _attachedResumeText = null;
                          });
                        },
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Remove attachment'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _resumeController,
              minLines: 6,
              maxLines: 10,
              decoration: const InputDecoration(
                hintText:
                    'Optional notes: key tools, projects, internships, leadership, freelance work...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: jobProvider.isLoading || !canAnalyze
                    ? null
                    : () => jobProvider.uploadResume(
                        _resumePayload(),
                        fileName:
                            _attachedResumeName ?? jobProvider.resumeFileName,
                        financialSummary: transactionProvider.summary,
                      ),
                icon: Icon(
                  jobProvider.isLoading
                      ? Icons.hourglass_top
                      : Icons.auto_graph,
                  size: 18,
                ),
                label: Text(
                  jobProvider.isLoading ? 'Analyzing...' : 'Analyze Profile',
                ),
              ),
            ),
            if (hasAnalysis) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI Resume Growth Readout',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    MarkdownMessage(
                      content: jobProvider.enhancedResume!,
                      textColor: AppTheme.textPrimary,
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () {
                        jobProvider.clearResume();
                        _resumeController.clear();
                        setState(() {
                          _attachedResumeName = null;
                          _attachedResumeText = null;
                        });
                      },
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Clear profile analysis'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRadarCard(JobProvider jobProvider) {
    final insight = jobProvider.growthInsight;
    if (insight == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Skill Radar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              insight.resumeHeadline,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            CareerRadarChart(points: insight.radarPoints),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: insight.strengths
                  .map((strength) => _metricPill(Icons.check_circle, strength))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpskillCard(JobProvider jobProvider) {
    final insight = jobProvider.growthInsight;
    if (insight == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.trending_up, color: AppTheme.secondaryColor),
                const SizedBox(width: 8),
                Text(
                  jobProvider.shouldUpskill
                      ? 'Fastest Income Lift'
                      : 'Best Upskill Moves',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (insight.missingSkills.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: insight.missingSkills
                    .map(
                      (skill) => Chip(
                        label: Text(skill),
                        backgroundColor: AppTheme.secondaryColor.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    )
                    .toList(),
              ),
            if (insight.missingSkills.isNotEmpty) const SizedBox(height: 12),
            ...insight.upskillSuggestions.map(
              (suggestion) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      suggestion.outcome,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      suggestion.reason,
                      style: const TextStyle(height: 1.45),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _metricPill(Icons.schedule, suggestion.timeline),
                        _metricPill(
                          Icons.savings_outlined,
                          '+RM${suggestion.expectedMonthlyLift.toStringAsFixed(0)}/mo',
                        ),
                      ],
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

  Widget _metricPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.primaryColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickResumeAttachment() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
      withData: true,
    );

    if (!mounted || result == null) {
      return;
    }

    final file = result.files.single;
    final extension = file.extension?.toLowerCase();
    final bytes = file.bytes;
    String? extractedText;

    if (bytes != null && extension == 'txt') {
      extractedText = utf8.decode(bytes, allowMalformed: true).trim();
    }

    setState(() {
      _attachedResumeName = file.name;
      _attachedResumeText = extractedText;
    });
  }

  String _resumePayload() {
    final typedNotes = _resumeController.text.trim();
    final parts = <String>[];

    if (_attachedResumeName != null && _attachedResumeName!.isNotEmpty) {
      parts.add('Attached CV: $_attachedResumeName');
    }
    if (_attachedResumeText != null && _attachedResumeText!.isNotEmpty) {
      parts.add(_attachedResumeText!);
    }
    if (typedNotes.isNotEmpty) {
      parts.add(typedNotes);
    }

    return parts.join('\n\n').trim();
  }

  void _showJobDetails(
    BuildContext context,
    JobOpportunity job,
    JobProvider provider,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: ListView(
              controller: scrollController,
              children: [
                Text(
                  job.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${job.company} • ${job.location}',
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildDetailChip(
                      Icons.attach_money,
                      job.salaryRange,
                      Colors.green,
                    ),
                    _buildDetailChip(
                      Icons.work_outline,
                      job.typeLabel,
                      AppTheme.primaryColor,
                    ),
                    _buildDetailChip(
                      Icons.radar,
                      '${job.matchPercentage.toStringAsFixed(0)}% match',
                      Colors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildInsightPanel(
                  title: 'Financial Impact Forecast',
                  icon: Icons.account_balance_wallet_outlined,
                  color: Colors.green,
                  body:
                      '${provider.financialImpactLabel(job)}\n${provider.forecastLabel(job)}',
                ),
                const SizedBox(height: 20),
                const Text(
                  'Description',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  job.description,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Matched Skills',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children:
                      (job.matchedSkills.isEmpty
                              ? job.requiredSkills.take(2)
                              : job.matchedSkills)
                          .map<Widget>(
                            (skill) => Chip(
                              label: Text(skill),
                              backgroundColor: AppTheme.secondaryColor
                                  .withValues(alpha: 0.12),
                            ),
                          )
                          .toList(),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Reason for Recommendation',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: Colors.blue,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Based on your profile, you are a strong match for this ${job.title} role. Your skills align well with the core requirements.',
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Save & Apply Externally'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInsightPanel({
    required String title,
    required IconData icon,
    required Color color,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
