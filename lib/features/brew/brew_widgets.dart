import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/models.dart';

class BrewStatusChip extends StatelessWidget {
  const BrewStatusChip({required this.status, super.key});

  final BrewStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      BrewStatus.pending => Theme.of(context).colorScheme.outline,
      BrewStatus.recommended => Theme.of(context).colorScheme.primary,
      BrewStatus.brewing => Theme.of(context).colorScheme.tertiary,
      BrewStatus.completed => Theme.of(context).colorScheme.secondary,
    };
    return Chip(
      avatar: Icon(_statusIcon(status), color: color, size: 17),
      label: Text(brewStatusLabel(status)),
      visualDensity: VisualDensity.compact,
    );
  }
}

class RecipeMetrics extends StatelessWidget {
  const RecipeMetrics({required this.recipe, super.key});

  final BrewRecipe recipe;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 620;
        final itemWidth = compact
            ? constraints.maxWidth
            : (constraints.maxWidth - 24) / 3;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: itemWidth,
              child: _MetricCard(
                icon: Icons.scale_outlined,
                label: '원두 양',
                value: '${recipe.grindAmount.toStringAsFixed(0)} g',
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _MetricCard(
                icon: Icons.thermostat_outlined,
                label: '물 온도',
                value: '${recipe.waterTemperature.toStringAsFixed(0)} °C',
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _MetricCard(
                icon: Icons.timer_outlined,
                label: '브루 시간',
                value: formatBrewDuration(recipe.brewTime),
              ),
            ),
          ],
        );
      },
    );
  }
}

class ConfidenceCard extends StatelessWidget {
  const ConfidenceCard({
    required this.uncertainty,
    required this.modelVersion,
    super.key,
  });

  final double uncertainty;
  final String modelVersion;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (uncertainty) {
      <= 0.30 => (
        Icons.verified_outlined,
        '높은 예측 신뢰도',
        '비슷한 원두와 레시피의 피드백이 충분합니다.',
      ),
      <= 0.60 => (
        Icons.insights_outlined,
        '보통 예측 신뢰도',
        '피드백을 남기면 다음 추천이 더 정교해집니다.',
      ),
      _ => (
        Icons.auto_awesome_outlined,
        '아직 취향을 학습 중이에요',
        '안전한 범위에서 새로운 조합을 탐색한 추천입니다.',
      ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.tertiary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(message),
                  const SizedBox(height: 8),
                  Text(
                    '모델 $modelVersion',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BrewMissingState extends StatelessWidget {
  const BrewMissingState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.coffee_outlined, size: 52),
            const SizedBox(height: 16),
            Text(
              '브루 기록을 찾을 수 없습니다.',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}

String brewStatusLabel(BrewStatus status) => switch (status) {
  BrewStatus.pending => '추천 준비 중',
  BrewStatus.recommended => '브루 준비',
  BrewStatus.brewing => '브루 중',
  BrewStatus.completed => '피드백 완료',
};

String formatBrewDuration(int seconds) {
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  return remainder == 0
      ? '$minutes분'
      : '$minutes분 ${remainder.toString().padLeft(2, '0')}초';
}

String formatBrewDate(DateTime date) {
  return DateFormat('yyyy.MM.dd HH:mm').format(date.toLocal());
}

IconData _statusIcon(BrewStatus status) => switch (status) {
  BrewStatus.pending => Icons.hourglass_top,
  BrewStatus.recommended => Icons.receipt_long_outlined,
  BrewStatus.brewing => Icons.timer_outlined,
  BrewStatus.completed => Icons.check_circle_outline,
};

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
