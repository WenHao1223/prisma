import 'package:uuid/uuid.dart';

import '../models/financial_summary.dart';
import '../models/growth_insight.dart';
import '../models/job_opportunity.dart';

class JobService {
  final Uuid uuid = const Uuid();

  static const Map<String, List<String>> _certificationPaths = {
    'Flutter': ['Flutter Portfolio Sprint'],
    'Dart': ['Dart Foundations Badge'],
    'Firebase': ['Firebase App Delivery Certificate'],
    'SQL': ['Google Data Analytics'],
    'Python': ['Python for Everybody'],
    'Prompt Engineering': ['OpenAI Prompt Engineering Essentials'],
    'Figma': ['Google UX Design'],
    'Data Visualization': ['Microsoft Power BI Data Analyst'],
    'Client Communication': ['Freelancer Client Discovery Workshop'],
    'Automation': ['Zapier AI Automation Credential'],
  };

  Future<List<JobOpportunity>> getRecommendedJobs({String? resumeText}) async {
    await Future.delayed(const Duration(milliseconds: 600));

    final resumeSkills = _extractSkills(resumeText ?? '');
    final opportunities = _seedOpportunities();

    return opportunities.map((job) {
      final matchedSkills = job.requiredSkills
          .where((skill) => resumeSkills.contains(skill))
          .toList();
      final missingSkills = job.requiredSkills
          .where((skill) => !resumeSkills.contains(skill))
          .toList();
      final baseMatch = resumeSkills.isEmpty
          ? 58.0
          : (matchedSkills.length / job.requiredSkills.length) * 100;
      final matchScore = (baseMatch + _resumeSignalBonus(resumeText, job))
          .clamp(42.0, 96.0);

      return JobOpportunity(
        id: job.id,
        title: job.title,
        company: job.company,
        location: job.location,
        jobType: job.jobType,
        salaryMin: job.salaryMin,
        salaryMax: job.salaryMax,
        salary: job.salary,
        matchPercentage: matchScore,
        description: job.description,
        requiredSkills: job.requiredSkills,
        matchedSkills: matchedSkills,
        missingSkills: missingSkills,
        recommendedCertifications: _certificationsFor(missingSkills),
        recommendationReason: _recommendationReason(
          matchedSkills: matchedSkills,
          missingSkills: missingSkills,
          job: job,
        ),
        jobUrl: job.jobUrl,
      );
    }).toList();
  }

  Future<String> enhanceResume(String resumeText) async {
    await Future.delayed(const Duration(milliseconds: 450));
    final skills = _extractSkills(resumeText);
    final keywords = skills.isEmpty ? 'adaptability, student leadership' : skills.join(', ');

    return '''
## Growth Snapshot
- **Strength signal:** Your CV already points toward $keywords.
- **Money angle:** Prioritize roles that convert those skills into monthly income fast.
- **Upgrade next:** Add one measurable outcome for each project or internship.

### Recruiter-ready rewrite
> Student builder with hands-on exposure to ${skills.take(3).join(', ').ifEmpty('digital tools and operations')}, focused on converting class projects into paid outcomes.

### Fast improvements
1. Quantify one achievement with time saved, revenue earned, or users supported.
2. Move your strongest technical tools into the top third of the CV.
3. Add a "Freelance / Campus Projects" section if you have side work.
''';
  }

  GrowthInsight buildGrowthInsight({
    required List<JobOpportunity> jobs,
    required String resumeText,
    FinancialSummary? financialSummary,
  }) {
    final resumeSkills = _extractSkills(resumeText);
    final topJobs = jobs.take(3).toList();
    final skillUniverse = <String>{
      for (final job in topJobs) ...job.requiredSkills,
    }.take(5).toList();

    final radarPoints = skillUniverse
        .map(
          (skill) => SkillRadarPoint(
            label: skill,
            userScore: resumeSkills.contains(skill) ? 82 : 28,
            marketScore: 88,
          ),
        )
        .toList();

    final strengths = <String>{
      if (resumeSkills.isNotEmpty) ...resumeSkills.take(3),
      if (resumeSkills.isEmpty) 'Generalist student profile',
      'Learns across tools quickly',
    }.toList();

    final missingSkills = <String>{
      for (final job in topJobs) ...job.missingSkills,
    }.take(4).toList();

    final incomePressure = financialSummary == null
        ? false
        : financialSummary.totalEarnings <= financialSummary.totalExpenses ||
            financialSummary.budgetRemaining < financialSummary.monthlyBudget * 0.18;

    return GrowthInsight(
      resumeHeadline: resumeSkills.isEmpty
          ? 'Your profile is still broad. A clearer skills story will raise your pay ceiling.'
          : 'Your strongest signal is ${resumeSkills.take(3).join(', ')}, which already maps to paid student work.',
      marketSummary: incomePressure
          ? 'Because cash flow looks tight, the best next move is a role that pays quickly and closes 1-2 skill gaps at the same time.'
          : 'You have room to aim slightly higher, so the focus is on internships and freelance work that compound into better pay later.',
      strengths: strengths,
      missingSkills: missingSkills,
      radarPoints: radarPoints,
      upskillSuggestions: _buildUpskillSuggestions(missingSkills, incomePressure),
    );
  }

  double estimateMonthlyRepayment(FinancialSummary? summary) {
    if (summary == null || summary.totalDebt <= 0) {
      return 250;
    }
    return (summary.totalDebt / 36).clamp(180, 650).toDouble();
  }

  List<JobOpportunity> _seedOpportunities() {
    return [
      JobOpportunity(
        id: uuid.v4(),
        title: 'Flutter Product Intern',
        company: 'CampusPay Labs',
        location: 'Kuala Lumpur (Hybrid)',
        jobType: JobType.internship,
        salaryMin: 3200,
        salaryMax: 4200,
        salary: 3800,
        matchPercentage: 0,
        description: 'Ship student-facing app features, QA flows, and UI polish with a product squad.',
        requiredSkills: ['Flutter', 'Dart', 'Firebase', 'Git'],
        jobUrl: 'https://example.com/jobs/flutter-product-intern',
      ),
      JobOpportunity(
        id: uuid.v4(),
        title: 'Freelance UI Builder',
        company: 'LaunchKit Studio',
        location: 'Remote',
        jobType: JobType.freelance,
        salaryMin: 2500,
        salaryMax: 3800,
        salary: 3200,
        matchPercentage: 0,
        description: 'Turn Figma files into polished landing pages and mobile UI components for startups.',
        requiredSkills: ['Figma', 'Flutter', 'UI/UX', 'Client Communication'],
        jobUrl: 'https://example.com/jobs/freelance-ui-builder',
      ),
      JobOpportunity(
        id: uuid.v4(),
        title: 'Data Analyst Intern',
        company: 'FinSight Analytics',
        location: 'Petaling Jaya',
        jobType: JobType.internship,
        salaryMin: 2800,
        salaryMax: 3600,
        salary: 3300,
        matchPercentage: 0,
        description: 'Support dashboards, reporting, and spend-pattern analysis for consumer finance teams.',
        requiredSkills: ['SQL', 'Excel', 'Python', 'Data Visualization'],
        jobUrl: 'https://example.com/jobs/data-analyst-intern',
      ),
      JobOpportunity(
        id: uuid.v4(),
        title: 'AI Automation Intern',
        company: 'OpsPilot AI',
        location: 'Bangsar South',
        jobType: JobType.internship,
        salaryMin: 3500,
        salaryMax: 4500,
        salary: 4100,
        matchPercentage: 0,
        description: 'Build internal AI workflows, prompt libraries, and operations automations for fintech teams.',
        requiredSkills: ['Python', 'Prompt Engineering', 'APIs', 'Automation'],
        jobUrl: 'https://example.com/jobs/ai-automation-intern',
      ),
      JobOpportunity(
        id: uuid.v4(),
        title: 'Freelance Social Commerce Assistant',
        company: 'SideHustle Partners',
        location: 'Remote',
        jobType: JobType.freelance,
        salaryMin: 1800,
        salaryMax: 2800,
        salary: 2400,
        matchPercentage: 0,
        description: 'Manage content calendars, lightweight analytics, and campaign reporting for student brands.',
        requiredSkills: ['Copywriting', 'Canva', 'Analytics', 'Client Communication'],
        jobUrl: 'https://example.com/jobs/social-commerce-assistant',
      ),
    ];
  }

  List<String> _extractSkills(String resumeText) {
    final text = resumeText.toLowerCase();
    final canonicalSkills = <String, List<String>>{
      'Flutter': ['flutter'],
      'Dart': ['dart'],
      'Firebase': ['firebase'],
      'Git': ['git', 'github'],
      'Figma': ['figma'],
      'UI/UX': ['ui/ux', 'ux', 'wireframe', 'prototype'],
      'Client Communication': ['client', 'stakeholder', 'presentation'],
      'SQL': ['sql'],
      'Excel': ['excel', 'spreadsheet'],
      'Python': ['python'],
      'Data Visualization': ['power bi', 'tableau', 'dashboard', 'data visualization'],
      'Prompt Engineering': ['prompt', 'llm', 'openai'],
      'APIs': ['api', 'rest'],
      'Automation': ['automation', 'zapier', 'workflow'],
      'Copywriting': ['copywriting', 'content writing'],
      'Canva': ['canva'],
      'Analytics': ['analytics', 'ga4', 'google analytics'],
    };

    final detected = <String>[];
    canonicalSkills.forEach((skill, aliases) {
      if (aliases.any(text.contains)) {
        detected.add(skill);
      }
    });
    return detected;
  }

  double _resumeSignalBonus(String? resumeText, JobOpportunity job) {
    if (resumeText == null || resumeText.trim().isEmpty) {
      return 0;
    }
    final lowered = resumeText.toLowerCase();
    final titleBonus = lowered.contains(job.title.split(' ').first.toLowerCase()) ? 6.0 : 0.0;
    final projectBonus = lowered.contains('project') || lowered.contains('intern') ? 5.0 : 0.0;
    return titleBonus + projectBonus;
  }

  List<String> _certificationsFor(List<String> missingSkills) {
    return missingSkills
        .expand<String>((skill) => _certificationPaths[skill] ?? const [])
        .take(3)
        .toSet()
        .toList();
  }

  String _recommendationReason({
    required List<String> matchedSkills,
    required List<String> missingSkills,
    required JobOpportunity job,
  }) {
    if (matchedSkills.isEmpty) {
      return 'Strong pay-to-learning ratio: this ${job.typeLabel.toLowerCase()} can build a clear first income story quickly.';
    }
    final matched = matchedSkills.take(2).join(' and ');
    if (missingSkills.isEmpty) {
      return 'You already match the core stack through $matched, so this is a high-conversion application.';
    }
    return 'You already bring $matched. Closing ${missingSkills.first} would make this role much easier to win.';
  }

  List<UpskillSuggestion> _buildUpskillSuggestions(
    List<String> missingSkills,
    bool incomePressure,
  ) {
    final focusSkills = missingSkills.isEmpty
        ? ['Client Communication', 'Data Visualization']
        : missingSkills;

    return focusSkills.take(3).map((skill) {
      final title = (_certificationPaths[skill] ?? ['$skill Micro-Credential']).first;
      final lift = switch (skill) {
        'Prompt Engineering' || 'Automation' => 900.0,
        'Flutter' || 'Firebase' || 'Python' => 800.0,
        'SQL' || 'Data Visualization' => 700.0,
        _ => 500.0,
      };

      return UpskillSuggestion(
        title: title,
        outcome: 'Targets $skill-driven roles',
        reason: incomePressure
            ? 'Your finances suggest you need skills that turn into paid work fast.'
            : 'This closes one of the clearest gaps in the highest-paying matches.',
        timeline: incomePressure ? '2-4 weeks' : '3-6 weeks',
        expectedMonthlyLift: lift,
      );
    }).toList();
  }
}

extension on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}
