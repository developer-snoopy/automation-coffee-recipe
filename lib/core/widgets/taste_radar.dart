import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/models.dart';

const _tasteLabels = <String>['균형', '여운', '단맛', '산미', '바디'];

class TasteRadar extends StatelessWidget {
  const TasteRadar({
    required this.taste,
    this.target,
    this.size = 240,
    super.key,
  });

  final TasteVector taste;
  final TasteVector? target;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _semanticLabel,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _TasteRadarPainter(
            taste: taste,
            target: target,
            colorScheme: Theme.of(context).colorScheme,
            textStyle: Theme.of(context).textTheme.labelMedium!,
          ),
        ),
      ),
    );
  }

  String get _semanticLabel {
    final values = taste.values;
    return List.generate(
      values.length,
      (index) => '${_tasteLabels[index]} ${values[index].toStringAsFixed(1)}점',
    ).join(', ');
  }
}

class TasteEditor extends StatelessWidget {
  const TasteEditor({
    required this.value,
    required this.onChanged,
    this.compact = false,
    super.key,
  });

  final TasteVector value;
  final ValueChanged<TasteVector> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final radar = TasteRadar(taste: value, size: compact ? 200 : 250);
    final sliders = Column(
      children: List.generate(_tasteLabels.length, (index) {
        final current = value.values[index];
        return Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(
                _tasteLabels[index],
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: Slider(
                value: current,
                min: 1,
                max: 5,
                divisions: 8,
                label: current.toStringAsFixed(1),
                onChanged: (next) => onChanged(_withValue(index, next)),
              ),
            ),
            SizedBox(
              width: 32,
              child: Text(current.toStringAsFixed(1), textAlign: TextAlign.end),
            ),
          ],
        );
      }),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!compact && constraints.maxWidth >= 620) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              radar,
              const SizedBox(width: 24),
              Expanded(child: sliders),
            ],
          );
        }
        return Column(children: [radar, const SizedBox(height: 8), sliders]);
      },
    );
  }

  TasteVector _withValue(int index, double next) {
    return switch (index) {
      0 => value.copyWith(balance: next),
      1 => value.copyWith(aftertaste: next),
      2 => value.copyWith(sweet: next),
      3 => value.copyWith(acidity: next),
      _ => value.copyWith(body: next),
    };
  }
}

class _TasteRadarPainter extends CustomPainter {
  const _TasteRadarPainter({
    required this.taste,
    required this.target,
    required this.colorScheme,
    required this.textStyle,
  });

  final TasteVector taste;
  final TasteVector? target;
  final ColorScheme colorScheme;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.34;
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = colorScheme.outlineVariant;

    for (var level = 1; level <= 5; level++) {
      canvas.drawPath(
        _polygon(center, radius * level / 5, const [1, 1, 1, 1, 1]),
        gridPaint,
      );
    }
    for (var index = 0; index < 5; index++) {
      canvas.drawLine(center, _point(center, radius, index), gridPaint);
    }

    if (target case final targetTaste?) {
      final targetPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = colorScheme.tertiary.withValues(alpha: 0.8);
      canvas.drawPath(
        _polygon(center, radius, targetTaste.values),
        targetPaint,
      );
    }

    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = colorScheme.primary.withValues(alpha: 0.18);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..color = colorScheme.primary;
    final path = _polygon(center, radius, taste.values);
    canvas
      ..drawPath(path, fill)
      ..drawPath(path, stroke);

    for (var index = 0; index < 5; index++) {
      final point = _point(center, radius * taste.values[index] / 5, index);
      canvas.drawCircle(point, 4, Paint()..color = colorScheme.primary);
      _paintLabel(canvas, center, radius, index);
    }
  }

  Path _polygon(Offset center, double radius, List<double> values) {
    final path = Path();
    for (var index = 0; index < 5; index++) {
      final point = _point(center, radius * values[index] / 5, index);
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  Offset _point(Offset center, double radius, int index) {
    final angle = -math.pi / 2 + index * math.pi * 2 / 5;
    return Offset(
      center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius,
    );
  }

  void _paintLabel(Canvas canvas, Offset center, double radius, int index) {
    final anchor = _point(center, radius + 24, index);
    final painter = TextPainter(
      text: TextSpan(
        text: _tasteLabels[index],
        style: textStyle.copyWith(color: colorScheme.onSurface),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(anchor.dx - painter.width / 2, anchor.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _TasteRadarPainter oldDelegate) {
    return oldDelegate.taste != taste ||
        oldDelegate.target != target ||
        oldDelegate.colorScheme != colorScheme;
  }
}
