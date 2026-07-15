import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../core/widgets/taste_radar.dart';
import '../../domain/models.dart';
import '../../state/app_controller.dart';
import 'brew_widgets.dart';

class RecipePage extends StatefulWidget {
  const RecipePage({required this.requestId, super.key});

  final String requestId;

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  Future<BrewRequest?>? _request;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _request ??= AppScope.of(
      context,
      listen: false,
    ).getBrewRequest(widget.requestId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '홈',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.close),
        ),
        title: const Text('맞춤 레시피'),
      ),
      body: FutureBuilder<BrewRequest?>(
        future: _request,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('레시피를 불러오지 못했습니다: ${snapshot.error}'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final request = snapshot.data;
          if (request == null) return const BrewMissingState();
          return _RecipeContent(request: request);
        },
      ),
    );
  }
}

class _RecipeContent extends StatelessWidget {
  const _RecipeContent({required this.request});

  final BrewRequest request;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return SingleChildScrollView(
      child: PageFrame(
        maxWidth: 940,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.beanSnapshot.name,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${request.beanSnapshot.origin} · '
                        '${request.beanSnapshot.variety}',
                      ),
                    ],
                  ),
                ),
                BrewStatusChip(status: request.status),
              ],
            ),
            const SizedBox(height: 24),
            RecipeMetrics(recipe: request.recommendedRecipe),
            const SizedBox(height: 16),
            ConfidenceCard(
              uncertainty: request.predictionUncertainty,
              modelVersion: request.modelVersion,
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final radar = TasteRadar(
                      taste: request.predictedTaste,
                      target: request.tastePreferenceSnapshot,
                      size: 250,
                    );
                    final description = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '예상되는 맛',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        const Text('채워진 영역은 모델의 예상 맛이고, 선으로 표시된 영역은 원하는 맛입니다.'),
                        const SizedBox(height: 18),
                        _TasteDifference(request: request),
                      ],
                    );
                    if (constraints.maxWidth >= 640) {
                      return Row(
                        children: [
                          radar,
                          const SizedBox(width: 28),
                          Expanded(child: description),
                        ],
                      );
                    }
                    return Column(children: [radar, description]);
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            _primaryAction(context, controller),
            if (request.status == BrewStatus.completed) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: controller.isBusy ? null : () => _repeat(context),
                icon: const Icon(Icons.replay),
                label: const Text('이 취향으로 새 레시피 만들기'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _primaryAction(BuildContext context, AppController controller) {
    return switch (request.status) {
      BrewStatus.pending => const FilledButton(
        onPressed: null,
        child: Text('추천 준비 중'),
      ),
      BrewStatus.recommended => FilledButton.icon(
        onPressed: controller.isBusy ? null : () => _start(context),
        icon: const Icon(Icons.play_arrow),
        label: const Text('가이드 브루 시작'),
      ),
      BrewStatus.brewing => FilledButton.icon(
        onPressed: () => context.go('/brew/${request.id}/timer'),
        icon: const Icon(Icons.timer_outlined),
        label: const Text('브루 타이머로 돌아가기'),
      ),
      BrewStatus.completed => FilledButton.icon(
        onPressed: () => context.go('/history'),
        icon: const Icon(Icons.check),
        label: const Text('피드백이 반영되었습니다'),
      ),
    };
  }

  Future<void> _start(BuildContext context) async {
    final started = await AppScope.of(
      context,
      listen: false,
    ).startBrew(request);
    if (started && context.mounted) {
      context.go('/brew/${request.id}/timer');
    }
  }

  Future<void> _repeat(BuildContext context) async {
    final id = await AppScope.of(context, listen: false).repeatBrew(request);
    if (id != null && context.mounted) context.go('/brew/$id');
  }
}

class _TasteDifference extends StatelessWidget {
  const _TasteDifference({required this.request});

  final BrewRequest request;

  @override
  Widget build(BuildContext context) {
    const labels = ['균형', '여운', '단맛', '산미', '바디'];
    final predicted = request.predictedTaste.values;
    final target = request.tastePreferenceSnapshot.values;
    return Column(
      children: [
        for (var index = 0; index < labels.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(width: 42, child: Text(labels[index])),
                Expanded(
                  child: LinearProgressIndicator(
                    value: 1 - (predicted[index] - target[index]).abs() / 4,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 10),
                Text(predicted[index].toStringAsFixed(1)),
              ],
            ),
          ),
      ],
    );
  }
}
