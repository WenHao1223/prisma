class UserProfile {
  final String name;
  final String email;
  final double monthlyBudget;
  final bool aiNotificationEnabled;
  final bool frictionEnabled;
  final bool guiltEnabled;
  final String aiPersonality; // 'friendly', 'strict', 'motivational'

  UserProfile({
    required this.name,
    required this.email,
    required this.monthlyBudget,
    required this.aiNotificationEnabled,
    required this.frictionEnabled,
    required this.guiltEnabled,
    required this.aiPersonality,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    double? monthlyBudget,
    bool? aiNotificationEnabled,
    bool? frictionEnabled,
    bool? guiltEnabled,
    String? aiPersonality,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      aiNotificationEnabled:
          aiNotificationEnabled ?? this.aiNotificationEnabled,
      frictionEnabled: frictionEnabled ?? this.frictionEnabled,
      guiltEnabled: guiltEnabled ?? this.guiltEnabled,
      aiPersonality: aiPersonality ?? this.aiPersonality,
    );
  }
}

class UserService {
  /// Returns the current user profile.
  Future<UserProfile> getProfile() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _defaultProfile;
  }

  /// Updates the user profile.
  Future<UserProfile> updateProfile(UserProfile updatedProfile) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _defaultProfile = updatedProfile;
    return _defaultProfile;
  }

  /// Updates the AI personality setting.
  Future<void> setAiPersonality(String personality) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _defaultProfile = _defaultProfile.copyWith(aiPersonality: personality);
  }

  /// Toggles friction notifications on/off.
  Future<void> toggleFrictionNotifications(bool enabled) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _defaultProfile = _defaultProfile.copyWith(frictionEnabled: enabled);
  }

  /// Clears all locally stored data (simulated).
  Future<void> clearAllData() async {
    await Future.delayed(const Duration(seconds: 1));
    _defaultProfile = UserProfile(
      name: 'User',
      email: 'user@example.com',
      monthlyBudget: 2000,
      aiNotificationEnabled: true,
      frictionEnabled: true,
      guiltEnabled: true,
      aiPersonality: 'friendly',
    );
  }
}

UserProfile _defaultProfile = UserProfile(
  name: 'Wen Hao',
  email: 'wen.hao@example.com',
  monthlyBudget: 2000.00,
  aiNotificationEnabled: true,
  frictionEnabled: true,
  guiltEnabled: true,
  aiPersonality: 'motivational',
);
