import 'package:flutter/foundation.dart';
import '../models/financial_summary.dart';
import '../models/growth_insight.dart';
import '../models/job_opportunity.dart';
import '../services/job_service.dart';

class JobProvider extends ChangeNotifier {
  final JobService _jobService = JobService();

  List<JobOpportunity> _jobs = [];
  bool _isLoading = false;
  String? _resumeText;
  String? _resumeFileName;
  String? _enhancedResume;
  FinancialSummary? _financialSummary;
  GrowthInsight? _growthInsight;
  String _error = '';

  List<JobOpportunity> get jobs => List.unmodifiable(_jobs);
  bool get isLoading => _isLoading;
  String? get resumeText => _resumeText;
  String? get resumeFileName => _resumeFileName;
  String? get enhancedResume => _enhancedResume;
  GrowthInsight? get growthInsight => _growthInsight;
  String get error => _error;
  bool get hasResume => _resumeText != null && _resumeText!.isNotEmpty;
  bool get hasGrowthInsight => _growthInsight != null;
  bool get shouldUpskill {
    final summary = _financialSummary;
    if (summary == null) {
      return _growthInsight != null;
    }
    return summary.totalEarnings <= summary.totalExpenses ||
        summary.budgetRemaining < summary.monthlyBudget * 0.18;
  }

  /// Fetch job recommendations (optionally based on a resume).
  Future<void> fetchJobs({
    String? resumeText,
    FinancialSummary? financialSummary,
  }) async {
    _isLoading = true;
    _error = '';
    _financialSummary = financialSummary ?? _financialSummary;
    notifyListeners();

    try {
      _jobs = await _jobService.getRecommendedJobs(resumeText: resumeText);
      _jobs.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
      if (resumeText != null && resumeText.trim().isNotEmpty) {
        _growthInsight = _jobService.buildGrowthInsight(
          jobs: _jobs,
          resumeText: resumeText,
          financialSummary: _financialSummary,
        );
      }
    } catch (e) {
      _error = 'Failed to load job opportunities.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Upload and enhance a resume.
  Future<void> uploadResume(
    String text, {
    String? fileName,
    FinancialSummary? financialSummary,
  }) async {
    _resumeText = text.trim();
    _resumeFileName = fileName;
    _financialSummary = financialSummary ?? _financialSummary;
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      _enhancedResume = await _jobService.enhanceResume(text);
      _jobs = await _jobService.getRecommendedJobs(resumeText: _resumeText);
      _jobs.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
      _growthInsight = _jobService.buildGrowthInsight(
        jobs: _jobs,
        resumeText: _resumeText!,
        financialSummary: _financialSummary,
      );
    } catch (e) {
      _error = 'Failed to enhance resume.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear resume data.
  void clearResume() {
    _resumeText = null;
    _resumeFileName = null;
    _enhancedResume = null;
    _growthInsight = null;
    notifyListeners();
  }

  String financialImpactLabel(JobOpportunity job) {
    final monthlyRepayment = _jobService.estimateMonthlyRepayment(_financialSummary);
    final monthsCovered = (job.salary / monthlyRepayment).floor().clamp(1, 24);
    return 'This ${job.typeLabel.toLowerCase()} covers about $monthsCovered months of your PTPTN repayments.';
  }

  String forecastLabel(JobOpportunity job) {
    final summary = _financialSummary;
    if (summary == null) {
      return 'Projected monthly income: RM${job.salary.toStringAsFixed(0)} if you land this role.';
    }
    final improvedBuffer =
        summary.budgetRemaining + (job.salary * 0.35).clamp(500, job.salary);
    return 'If you save just part of it, your monthly buffer could rise to roughly RM${improvedBuffer.toStringAsFixed(0)}.';
  }
}
