enum JobType { fullTime, partTime, contract, freelance, internship }

class JobOpportunity {
  final String id;
  final String title;
  final String company;
  final String location;
  final JobType jobType;
  final double salaryMin;
  final double salaryMax;
  final double matchPercentage; // 0.0 - 100.0
  final String description;
  final List<String> requiredSkills;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final List<String> recommendedCertifications;
  final String recommendationReason;
  final String jobUrl;
  final double salary;

  JobOpportunity({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.jobType,
    required this.salaryMin,
    required this.salaryMax,
    required this.matchPercentage,
    required this.description,
    required this.requiredSkills,
    this.matchedSkills = const [],
    this.missingSkills = const [],
    this.recommendedCertifications = const [],
    this.recommendationReason = '',
    required this.jobUrl,
    required this.salary,
  });

  String get salaryRange =>
      'RM${salaryMin.toStringAsFixed(0)} - RM${salaryMax.toStringAsFixed(0)}';

  String get typeLabel => switch (jobType) {
        JobType.fullTime => 'Full-Time',
        JobType.partTime => 'Part-Time',
        JobType.contract => 'Contract',
        JobType.freelance => 'Freelance',
        JobType.internship => 'Internship',
      };

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'company': company,
    'location': location,
    'jobType': jobType.name,
    'salaryMin': salaryMin,
    'salaryMax': salaryMax,
    'salary': salary, // <-- add this
    'matchPercentage': matchPercentage,
    'description': description,
    'requiredSkills': requiredSkills,
    'matchedSkills': matchedSkills,
    'missingSkills': missingSkills,
    'recommendedCertifications': recommendedCertifications,
    'recommendationReason': recommendationReason,
    'jobUrl': jobUrl,
  };

  factory JobOpportunity.fromMap(Map<String, dynamic> map) => JobOpportunity(
    id: map['id'] as String,
    title: map['title'] as String,
    company: map['company'] as String,
    location: map['location'] as String,
    jobType: JobType.values.byName(map['jobType'] as String),
    salaryMin: (map['salaryMin'] as num).toDouble(),
    salaryMax: (map['salaryMax'] as num).toDouble(),
    salary: ((map['salary'] ?? ((map['salaryMin'] + map['salaryMax']) / 2))
            as num)
        .toDouble(),
    matchPercentage: (map['matchPercentage'] as num).toDouble(),
    description: map['description'] as String,
    requiredSkills: List<String>.from(map['requiredSkills'] as List),
    matchedSkills: List<String>.from(map['matchedSkills'] as List? ?? const []),
    missingSkills: List<String>.from(map['missingSkills'] as List? ?? const []),
    recommendedCertifications: List<String>.from(
      map['recommendedCertifications'] as List? ?? const [],
    ),
    recommendationReason: map['recommendationReason'] as String? ?? '',
    jobUrl: map['jobUrl'] as String,
  );
}
