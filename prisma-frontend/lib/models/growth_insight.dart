class SkillRadarPoint {
  final String label;
  final double userScore;
  final double marketScore;

  const SkillRadarPoint({
    required this.label,
    required this.userScore,
    required this.marketScore,
  });
}

class UpskillSuggestion {
  final String title;
  final String outcome;
  final String reason;
  final String timeline;
  final double expectedMonthlyLift;

  const UpskillSuggestion({
    required this.title,
    required this.outcome,
    required this.reason,
    required this.timeline,
    required this.expectedMonthlyLift,
  });
}

class GrowthInsight {
  final String resumeHeadline;
  final String marketSummary;
  final List<String> strengths;
  final List<String> missingSkills;
  final List<SkillRadarPoint> radarPoints;
  final List<UpskillSuggestion> upskillSuggestions;

  const GrowthInsight({
    required this.resumeHeadline,
    required this.marketSummary,
    required this.strengths,
    required this.missingSkills,
    required this.radarPoints,
    required this.upskillSuggestions,
  });
}
