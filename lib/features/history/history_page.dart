import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../core/widgets/taste_radar.dart';
import '../../domain/models.dart';
import '../brew/brew_widgets.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return SingleChildScrollView(
      child: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '브루 기록과 취향 변화',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            const Text('피드백이 쌓일수록 개인화 추천이 더 정교해집니다.'),
            const SizedBox(height: 24),
            StreamBuilder<List<BrewRequest>>(
              stream: controller.brewRequests,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('기록을 불러오지 못했습니다: ${snapshot.error}'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final brews = snapshot.data!;
                if (brews.isEmpty) {
                  return Center(
                    child: FilledButton(
                      onPressed: () => context.go('/brew/new'),
                      child: const Text('첫 브루 시작하기'),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HistorySummary(brews: brews),
                    const SizedBox(height: 24),
                    Text(
                      '전체 기록',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    for (final brew in brews)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _HistoryCard(brew: brew),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HistorySummary extends StatelessWidget {
  const _HistorySummary({required this.brews});

  final List<BrewRequest> brews;

  @override
  Widget build(BuildContext context) {
    final completed = brews
        .where((brew) => brew.status == BrewStatus.completed)
        .toList();
    final liked = completed
        .where((brew) => brew.feedback?.quickRating == QuickRating.up)
        .length;
    final detailed = completed
        .map((brew) => brew.feedback?.detailedTaste)
        .whereType<TasteVector>()
        .toList();
    final average = detailed.isEmpty ? null : _average(detailed);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stats = Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Stat(label: '총 브루', value: '${brews.length}회'),
            _Stat(label: '피드백', value: '${completed.length}회'),
            _Stat(
              label: '만족도',
              value: completed.isEmpty
                  ? '–'
                  : '${(liked / completed.length * 100).round()}%',
            ),
          ],
        );
        if (average == null || constraints.maxWidth < 720) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  stats,
                  if (average != null) ...[
                    const SizedBox(height: 14),
                    Center(child: TasteRadar(taste: average, size: 230)),
                    const Center(child: Text('최근 상세 피드백의 평균 Taste Map')),
                  ],
                ],
              ),
            ),
          );
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              children: [
                Expanded(child: stats),
                TasteRadar(taste: average, size: 230),
                const SizedBox(width: 12),
                const SizedBox(
                  width: 170,
                  child: Text('상세 피드백을 바탕으로 본 실제 맛의 평균입니다.'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  TasteVector _average(List<TasteVector> values) {
    double dimension(double Function(TasteVector value) read) {
      return values.fold<double>(0, (sum, value) => sum + read(value)) /
          values.length;
    }

    return TasteVector(
      balance: dimension((value) => value.balance),
      aftertaste: dimension((value) => value.aftertaste),
      sweet: dimension((value) => value.sweet),
      acidity: dimension((value) => value.acidity),
      body: dimension((value) => value.body),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.brew});

  final BrewRequest brew;

  @override
  Widget build(BuildContext context) {
    final rating = brew.feedback?.quickRating;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/brew/${brew.id}'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                child: Icon(
                  rating == QuickRating.up
                      ? Icons.thumb_up_outlined
                      : rating == QuickRating.down
                      ? Icons.thumb_down_outlined
                      : Icons.local_cafe_outlined,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brew.beanSnapshot.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(formatBrewDate(brew.createdAt)),
                    const SizedBox(height: 5),
                    Text(
                      '${brew.recommendedRecipe.grindAmount.toStringAsFixed(0)} g · '
                      '${brew.recommendedRecipe.waterTemperature.toStringAsFixed(0)} °C · '
                      '${formatBrewDuration(brew.recommendedRecipe.brewTime)}',
                    ),
                  ],
                ),
              ),
              BrewStatusChip(status: brew.status),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
