import 'package:flutter/foundation.dart';
import '../models/financial_summary.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';

class DashboardProvider extends ChangeNotifier {
  final TransactionService _transactionService = TransactionService();
  final UserService _userService = UserService();

  FinancialSummary? _summary;
  UserProfile? _profile;
  bool _isLoading = false;
  String _error = '';

  // Settings state
  bool _isSaving = false;

  FinancialSummary? get summary => _summary;
  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String get error => _error;
  bool get hasData => _summary != null && _profile != null;

  double get debtToIncomeRatio {
    final summary = _summary;
    if (summary == null || summary.totalEarnings <= 0) {
      return 0;
    }
    return summary.totalDebt / summary.totalEarnings;
  }

  double get emergencyFundMonths {
    final summary = _summary;
    if (summary == null || summary.totalExpenses <= 0) {
      return 0;
    }
    final monthlyBurn = summary.totalExpenses / 3;
    if (monthlyBurn <= 0) {
      return 0;
    }
    return summary.savings / monthlyBurn;
  }

  int get resilienceScore {
    final summary = _summary;
    if (summary == null) {
      return 0;
    }

    final debtPenalty = (debtToIncomeRatio * 55).clamp(0, 55);
    final fundScore = (emergencyFundMonths * 15).clamp(0, 45);
    final score = (100 - debtPenalty + fundScore).clamp(0, 100);
    return score.round();
  }

  double get debtFreedomProgress {
    final summary = _summary;
    if (summary == null) {
      return 0;
    }
    final referenceDebt = (summary.totalDebt + summary.savings).clamp(
      summary.totalDebt,
      double.infinity,
    );
    if (referenceDebt <= 0) {
      return 1;
    }
    return (summary.savings / referenceDebt).clamp(0, 1);
  }

  String get aiStrictnessMode {
    final profile = _profile;
    if (profile == null) {
      return 'chill';
    }
    return profile.aiPersonality == 'strict' ? 'savage' : 'chill';
  }

  /// Load all dashboard data.
  Future<void> loadDashboard() async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      final results = await Future.wait([
        _transactionService.getFinancialSummary(),
        _userService.getProfile(),
      ]);
      _summary = results[0] as FinancialSummary;
      _profile = results[1] as UserProfile;
    } catch (e) {
      _error = 'Failed to load dashboard data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update AI consultant personality.
  Future<void> updateAiPersonality(String personality) async {
    _isSaving = true;
    notifyListeners();

    try {
      await _userService.setAiPersonality(personality);
      _profile = _profile?.copyWith(aiPersonality: personality);
    } catch (e) {
      _error = 'Failed to update AI personality.';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Toggle friction notifications.
  Future<void> toggleFriction(bool enabled) async {
    await _userService.toggleFrictionNotifications(enabled);
    _profile = _profile?.copyWith(frictionEnabled: enabled);
    notifyListeners();
  }

  Future<void> updateStrictnessMode(String mode) async {
    final current = _profile;
    if (current == null) return;

    _isSaving = true;
    _error = '';
    notifyListeners();

    try {
      final nextProfile = switch (mode) {
        'savage' => current.copyWith(
            aiPersonality: 'strict',
            frictionEnabled: true,
            guiltEnabled: true,
          ),
        _ => current.copyWith(
            aiPersonality: 'friendly',
            frictionEnabled: false,
            guiltEnabled: false,
          ),
      };

      _profile = await _userService.updateProfile(nextProfile);
    } catch (e) {
      _error = 'Failed to update AI strictness.';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Update monthly budget.
  Future<void> updateMonthlyBudget(double budget) async {
    if (_profile == null) return;

    _profile = _profile?.copyWith(monthlyBudget: budget);
    await _userService.updateProfile(_profile!);
    notifyListeners();
  }

  /// Update user profile name.
  Future<void> updateProfileName(String name) async {
    if (_profile == null) return;

    _profile = _profile?.copyWith(name: name);
    await _userService.updateProfile(_profile!);
    notifyListeners();
  }

  /// Clear all data.
  Future<void> clearAllData() async {
    await _userService.clearAllData();
    _profile = await _userService.getProfile();
    _summary = null;
    notifyListeners();
    await loadDashboard();
  }

  /// Refresh dashboard.
  Future<void> refresh() async {
    await loadDashboard();
  }
}
