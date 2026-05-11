import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/spending_feedback.dart';
import '../theme/app_theme.dart';

/// Full-screen friction intervention triggered on high-value transactions.
/// Features a "Moment of Reflection" slider that the user must drag to confirm payment.
class FrictionScreen extends StatelessWidget {
  final ReflectionPrompt prompt;
  final VoidCallback onCancel;
  final Future<void> Function() onConfirmed;
  final bool isCompleting;

  const FrictionScreen({
    required this.prompt,
    required this.onCancel,
    required this.onConfirmed,
    required this.isCompleting,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF07141F).withValues(alpha: 0.95),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0D1B2A),
                  Color(0xFF1B263B),
                  Color(0xFF415A77),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: const Text(
                      '⏸️ Moment of Reflection',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        letterSpacing: 0.3,
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: -0.2, end: 0),

                  const Spacer(flex: 1),

                  // Transaction amount and merchant
                  Text(
                    'RM${prompt.amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Color(0xFFB0BEC5),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 400.ms, delay: 100.ms)
                      .slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 8),

                  Text(
                    prompt.merchant,
                    style: const TextStyle(
                      color: Color(0xFFCFD8DC),
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 400.ms, delay: 150.ms)
                      .slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 20),

                  // Main message with dynamic styling
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'This purchase will delay your\n',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text: '"${prompt.goalName}"',
                          style: const TextStyle(
                            color: Color(0xFFFFD54F),
                            fontSize: 32,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                            decoration: TextDecoration.underline,
                            decorationColor: Color(0xFFFFD54F),
                            decorationThickness: 2,
                          ),
                        ),
                        TextSpan(
                          text: '\ngoal by ${prompt.delayWeeks} week${prompt.delayWeeks > 1 ? 's' : ''}.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 500.ms, delay: 200.ms)
                      .slideY(begin: 0.15, end: 0),

                  const SizedBox(height: 16),

                  // Supporting message
                  Text(
                    prompt.supportingMessage,
                    style: const TextStyle(
                      color: Color(0xB3ECEFF1),
                      fontSize: 14,
                      height: 1.55,
                      fontWeight: FontWeight.w400,
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 500.ms, delay: 300.ms)
                      .slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 30),

                  // Moment of Reflection Slider
                  MomentOfReflectionSlider(
                    message: 'Proceed with purchase?',
                    isBusy: isCompleting,
                    onConfirmed: onConfirmed,
                  )
                      .animate()
                      .fadeIn(duration: 600.ms, delay: 400.ms)
                      .slideY(begin: 0.2, end: 0),

                  const SizedBox(height: 14),

                  // Cancel button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: isCompleting ? null : onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '✓ Cancel Payment',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 600.ms, delay: 500.ms)
                      .slideY(begin: 0.15, end: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive slider widget that requires user to drag to confirm payment.
/// Provides tactile feedback to encourage mindful decision-making.
class MomentOfReflectionSlider extends StatefulWidget {
  final String message;
  final bool isBusy;
  final Future<void> Function() onConfirmed;

  const MomentOfReflectionSlider({
    required this.message,
    required this.isBusy,
    required this.onConfirmed,
  });

  @override
  State<MomentOfReflectionSlider> createState() =>
      _MomentOfReflectionSliderState();
}

class _MomentOfReflectionSliderState extends State<MomentOfReflectionSlider> {
  double _value = 0;
  bool _hasBeenDragged = false;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final knobTravel = math.max(screenWidth - 140, 120.0);
    final progress = (_value * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_hasBeenDragged)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Color.lerp(
                  Colors.white.withValues(alpha: 0.2),
                  const Color(0xFFFFD54F),
                  _value,
                )!,
              ),
            ),
            child: Text(
              'Progress: $progress% — Drag further to confirm',
              style: TextStyle(
                color: Color.lerp(
                  Colors.white70,
                  const Color(0xFFFFD54F),
                  _value,
                ),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
              .animate(key: ValueKey(_hasBeenDragged))
              .fadeIn(duration: 200.ms)
              .slideY(begin: -0.1, end: 0),
        if (_hasBeenDragged) const SizedBox(height: 12),
        const Text(
          'Slide all the way to confirm',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 12),

        // Interactive slider container
        Container(
          height: 70,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Color.lerp(
                Colors.white.withValues(alpha: 0.12),
                const Color(0xFFFFD54F),
                _value,
              )!,
              width: 1.5,
            ),
            boxShadow: [
              if (_value > 0)
                BoxShadow(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.1),
                  blurRadius: 12 + (_value * 8),
                  spreadRadius: _value * 2,
                ),
            ],
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Background slider track visual
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _value,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      const Color(0xFFFFD54F).withValues(alpha: 0.15),
                    ),
                  ),
                ),
              ),

              // Center text
              Center(
                child: AnimatedOpacity(
                  opacity: _value < 0.3 ? 1.0 : 0.5,
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    widget.isBusy ? 'Processing...' : widget.message,
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: _value < 0.3 ? 0.7 : 0.4,
                      ),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),

              // Draggable knob
              Positioned(
                left: 8 + (knobTravel * _value),
                child: GestureDetector(
                  onHorizontalDragUpdate: widget.isBusy
                      ? null
                      : (details) {
                          setState(() {
                            _hasBeenDragged = true;
                            _value = (_value + details.delta.dx / knobTravel)
                                .clamp(0.0, 1.0);
                          });
                        },
                  onHorizontalDragEnd: widget.isBusy
                      ? null
                      : (_) async {
                          if (_value > 0.9) {
                            await widget.onConfirmed();
                          } else if (_value > 0) {
                            setState(() => _value = 0);
                          }
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color.lerp(
                            Colors.white,
                            const Color(0xFFFFD54F),
                            _value,
                          )!,
                          Color.lerp(
                            const Color(0xFFECEFF1),
                            const Color(0xFFFBC02D),
                            _value,
                          )!,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFD54F)
                              .withValues(alpha: 0.3 + (_value * 0.4)),
                          blurRadius: 8 + (_value * 6),
                          offset: Offset(0, 2 + (_value * 2)),
                        ),
                      ],
                    ),
                    child: Icon(
                      widget.isBusy
                          ? Icons.hourglass_top
                          : (_value > 0.5
                              ? Icons.check_circle
                              : Icons.arrow_forward),
                      color: const Color(0xFF0D1B2A),
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
