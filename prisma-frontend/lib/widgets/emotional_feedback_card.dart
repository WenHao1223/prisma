import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/spending_feedback.dart';
import '../theme/app_theme.dart';

/// Displays emotional feedback (guilt/glory/mindfulness) after a transaction.
/// Shows different color palettes and styles based on the tone (cold/warm/neutral).
class EmotionalFeedbackCard extends StatefulWidget {
  final EmotionalFeedback feedback;
  final VoidCallback? onDismiss;

  const EmotionalFeedbackCard({
    required this.feedback,
    this.onDismiss,
  });

  @override
  State<EmotionalFeedbackCard> createState() => _EmotionalFeedbackCardState();
}

class _EmotionalFeedbackCardState extends State<EmotionalFeedbackCard>
    with TickerProviderStateMixin {
  late AnimationController _confettiController;

  @override
  void initState() {
    super.initState();
    if (widget.feedback.showConfetti) {
      _confettiController = AnimationController(
        duration: const Duration(milliseconds: 2500),
        vsync: this,
      )..forward();
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _getPalette(widget.feedback.tone);
    final icon = _getIconForFeedback(widget.feedback);

    return Stack(
      children: [
        // Main feedback card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: palette['gradient'] as List<Color>,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: (palette['shadow'] as Color).withValues(alpha: 0.25),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon and streak
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.feedback.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StreakBadge(
                    count: widget.feedback.streakCount,
                    tone: widget.feedback.tone,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Message
              Text(
                widget.feedback.message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 1.55,
                  letterSpacing: 0.15,
                ),
              ),

              // Confetti animation if applicable
              if (widget.feedback.showConfetti) ...[
                const SizedBox(height: 18),
                _buildConfettiAnimation(),
              ],

              // Dismiss hint
              if (widget.onDismiss != null) ...[
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: widget.onDismiss,
                  child: Text(
                    'Tap to dismiss →',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        )
            .animate()
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.15, end: 0),
      ],
    );
  }

  Widget _buildConfettiAnimation() {
    return SizedBox(
      height: 48,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ConfettiPiece(
              animation: _confettiController,
              angle: 0.2,
              color: const Color(0xFFFFD54F),
              delay: 0.ms,
            ),
            _ConfettiPiece(
              animation: _confettiController,
              angle: 0.5,
              color: const Color(0xFF66BB6A),
              delay: 50.ms,
            ),
            _ConfettiPiece(
              animation: _confettiController,
              angle: 0.8,
              color: const Color(0xFFFFB300),
              delay: 100.ms,
            ),
            _ConfettiPiece(
              animation: _confettiController,
              angle: 1.1,
              color: const Color(0xFF81C784),
              delay: 150.ms,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForFeedback(EmotionalFeedback feedback) {
    return switch (feedback.tone) {
      EmotionalFeedbackTone.cold => Icons.local_fire_department_rounded,
      EmotionalFeedbackTone.warm => Icons.sentiment_very_satisfied_rounded,
      EmotionalFeedbackTone.neutral => Icons.info_rounded,
    };
  }

  Map<String, dynamic> _getPalette(EmotionalFeedbackTone tone) {
    return switch (tone) {
      EmotionalFeedbackTone.cold => {
        'gradient': const [
          Color(0xFF455A64),
          Color(0xFF263238),
        ],
        'shadow': const Color(0xFF455A64),
        'accent': const Color(0xFF78909C),
      },
      EmotionalFeedbackTone.warm => {
        'gradient': const [
          Color(0xFFE0A800),
          Color(0xFF2E7D32),
        ],
        'shadow': const Color(0xFFE0A800),
        'accent': const Color(0xFFFBC02D),
      },
      EmotionalFeedbackTone.neutral => {
        'gradient': const [
          Color(0xFF546E7A),
          Color(0xFF1565C0),
        ],
        'shadow': const Color(0xFF546E7A),
        'accent': const Color(0xFF64B5F6),
      },
    };
  }
}

/// Streak counter badge showing consecutive days/weeks of budget adherence.
class StreakBadge extends StatelessWidget {
  final int count;
  final EmotionalFeedbackTone tone;

  const StreakBadge({
    required this.count,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final isAchievementTone = tone == EmotionalFeedbackTone.warm;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isAchievementTone
            ? Colors.white.withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isAchievementTone) const Text(
            '🔥',
            style: TextStyle(fontSize: 18),
          ),
          Text(
            '${count}x',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 20,
              height: isAchievementTone ? 0.9 : 1,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Streak',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated confetti particle for celebration effects.
class _ConfettiPiece extends StatelessWidget {
  final AnimationController animation;
  final double angle;
  final Color color;
  final Duration delay;

  const _ConfettiPiece({
    required this.animation,
    required this.angle,
    required this.color,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    final size = 8.0 + (angle * 4);

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = (animation.value - (delay.inMilliseconds / 2500))
            .clamp(0.0, 1.0) as double;
        
        // Bouncy cubic easing
        final easeValue = value < 0.5
            ? 4 * value * value * value
            : 1 - math.pow(-2 * value + 2, 3) / 2;

        return Transform.translate(
          offset: Offset(
            math.cos(angle) * 40 * easeValue,
            math.sin(angle) * 60 * easeValue - (easeValue * easeValue * 30),
          ),
          child: Opacity(
            opacity: 1.0 - (easeValue * 0.3),
            child: Transform.rotate(
              angle: easeValue * math.pi * 2,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Achievement milestone display showing goal progress or milestone celebrations.
class AchievementMilestone extends StatelessWidget {
  final String title;
  final String description;
  final int progressPercent;
  final Color primaryColor;

  const AchievementMilestone({
    required this.title,
    required this.description,
    required this.progressPercent,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.2),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  color: primaryColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: Colors.black.withValues(alpha: 0.6),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressPercent / 100,
              minHeight: 8,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$progressPercent% Complete',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 350.ms)
        .slideY(begin: 0.12, end: 0);
  }
}
