import 'transaction.dart';

enum EmotionalFeedbackTone { cold, warm, neutral }

enum SpendingFeedbackKind { overspending, achievement, mindful }

class ReflectionPrompt {
  final String merchant;
  final double amount;
  final TransactionCategory category;
  final String goalName;
  final int delayWeeks;
  final String message;
  final String supportingMessage;

  const ReflectionPrompt({
    required this.merchant,
    required this.amount,
    required this.category,
    required this.goalName,
    required this.delayWeeks,
    required this.message,
    required this.supportingMessage,
  });
}

class EmotionalFeedback {
  final SpendingFeedbackKind kind;
  final EmotionalFeedbackTone tone;
  final String title;
  final String message;
  final int streakCount;
  final bool showConfetti;

  const EmotionalFeedback({
    required this.kind,
    required this.tone,
    required this.title,
    required this.message,
    required this.streakCount,
    this.showConfetti = false,
  });
}
