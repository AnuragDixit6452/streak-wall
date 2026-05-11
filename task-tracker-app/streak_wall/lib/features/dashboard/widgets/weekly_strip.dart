import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/app_theme.dart';
import '../dashboard_provider.dart';

class WeeklyStrip extends StatelessWidget {
  final List<DayProgress> days;
  final DateTime today;

  const WeeklyStrip({
    super.key,
    required this.days,
    required this.today,
  });

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return const SizedBox(height: 72);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: days.map((day) {
        final date = DateTime.parse(day.date);
        final isToday = day.date == _fmt(today);
        return _DayCell(day: day, date: date, isToday: isToday);
      }).toList(),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DayProgress day;
  final DateTime date;
  final bool isToday;

  const _DayCell({
    required this.day,
    required this.date,
    required this.isToday,
  });

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final letter = _letters[date.weekday - 1];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          letter,
          style: GoogleFonts.urbanist(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: isToday ? AppColors.neonGreen : AppColors.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: day.ratio),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (_, value, __) {
            return CustomPaint(
              size: const Size(38, 38),
              painter: _MiniRingPainter(
                progress: value,
                isToday: isToday,
                isEmpty: day.totalTasks == 0,
              ),
              child: SizedBox(
                width: 38,
                height: 38,
                child: Center(
                  child: Text(
                    '${date.day}',
                    style: GoogleFonts.urbanist(
                      fontSize: 12,
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                      color: isToday
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MiniRingPainter extends CustomPainter {
  final double progress;
  final bool isToday;
  final bool isEmpty;

  const _MiniRingPainter({
    required this.progress,
    required this.isToday,
    required this.isEmpty,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 3.0;
    final radius = (size.width / 2) - strokeWidth / 2;

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = isEmpty
            ? AppColors.border.withValues(alpha: 0.3)
            : AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * progress,
        false,
        Paint()
          ..color = isToday ? AppColors.neonGreen : AppColors.electricBlue
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }

    // Today indicator dot below the ring
    if (isToday) {
      canvas.drawCircle(
        Offset(center.dx, size.height - 1),
        2,
        Paint()..color = AppColors.neonGreen,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniRingPainter old) =>
      old.progress != progress || old.isToday != isToday;
}
