import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/app_theme.dart';

// Converts a "#RRGGBB" hex string to a Flutter Color.
Color colorFromHex(String hex) {
  final code = hex.replaceFirst('#', '');
  return Color(int.parse('FF$code', radix: 16));
}

// ── Public widget ─────────────────────────────────────────────────────────────

Color _priorityColor(String priority) => switch (priority) {
      'high' => AppColors.hotRed,
      'low' => AppColors.electricBlue,
      _ => AppColors.neonYellow,
    };

IconData _categoryIcon(String category) => switch (category) {
      'physical' => Icons.fitness_center_rounded,
      'mental' => Icons.self_improvement_rounded,
      'work' => Icons.work_outline_rounded,
      _ => Icons.category_outlined,
    };

class TaskRing extends StatefulWidget {
  final String title;
  final String colorHex;
  final bool isCompleted;
  final String priority;
  final String category;
  // null = read-only (past day); non-null = interactive (today)
  final VoidCallback? onTap;

  const TaskRing({
    super.key,
    required this.title,
    required this.colorHex,
    required this.isCompleted,
    this.priority = 'medium',
    this.category = 'other',
    this.onTap,
  });

  @override
  State<TaskRing> createState() => _TaskRingState();
}

class _TaskRingState extends State<TaskRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      value: widget.isCompleted ? 1.0 : 0.0,
    );
    _progress = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  }

  @override
  void didUpdateWidget(TaskRing old) {
    super.didUpdateWidget(old);
    // Fired by the optimistic state update — animates before the server replies.
    if (widget.isCompleted != old.isCompleted) {
      widget.isCompleted ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFromHex(widget.colorHex);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.md,
        vertical: Spacing.xs,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: widget.isCompleted
                ? color.withValues(alpha: 0.35)
                : AppColors.border,
            width: 0.5,
          ),
          // Neon glow when completed — inspired by Apple Fitness ring completion
          boxShadow: widget.isCompleted
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.18),
                    blurRadius: 24,
                    spreadRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(20),
            splashColor: color.withValues(alpha: 0.08),
            highlightColor: color.withValues(alpha: 0.04),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Row(
                children: [
                  // ── Ring (CustomPaint) ─────────────────────────────────────
                  AnimatedBuilder(
                    animation: _progress,
                    builder: (_, __) => CustomPaint(
                      size: const Size(72, 72),
                      painter: _RingPainter(
                        progress: _progress.value,
                        color: color,
                        trackColor: color.withValues(alpha: 0.12),
                        strokeWidth: 9,
                      ),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: widget.isCompleted
                                ? Icon(
                                    Icons.check_rounded,
                                    key: const ValueKey('done'),
                                    color: color,
                                    size: 28,
                                  )
                                : Icon(
                                    Icons.radio_button_unchecked_rounded,
                                    key: const ValueKey('empty'),
                                    color: color.withValues(alpha: 0.3),
                                    size: 24,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.md),

                  // ── Task info ──────────────────────────────────────────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.urbanist(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: widget.isCompleted
                                ? AppColors.textPrimary
                                : AppColors.textPrimary.withValues(alpha: 0.65),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              _categoryIcon(widget.category),
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: _priorityColor(widget.priority)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                widget.priority.toUpperCase(),
                                style: GoogleFonts.urbanist(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: _priorityColor(widget.priority),
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.xs),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            widget.onTap != null
                                ? (widget.isCompleted
                                    ? 'Ring closed ✓'
                                    : 'Tap to close ring')
                                : (widget.isCompleted
                                    ? 'Completed ✓'
                                    : 'Not completed'),
                            key: ValueKey(
                                '${widget.isCompleted}_${widget.onTap != null}'),
                            style: GoogleFonts.urbanist(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: widget.isCompleted
                                  ? color
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Completion dot ─────────────────────────────────────────
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.isCompleted ? color : Colors.transparent,
                      border: Border.all(
                        color: widget.isCompleted
                            ? color
                            : color.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                      boxShadow: widget.isCompleted
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.7),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── CustomPainter ─────────────────────────────────────────────────────────────

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - (strokeWidth / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Track — dim version of the ring color
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    // Filled arc — sweeps clockwise from 12 o'clock
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
