import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../domain/models.dart';
import 'brew_widgets.dart';

class BrewTimerPage extends StatefulWidget {
  const BrewTimerPage({required this.requestId, super.key});

  final String requestId;

  @override
  State<BrewTimerPage> createState() => _BrewTimerPageState();
}

class _BrewTimerPageState extends State<BrewTimerPage> {
  BrewRequest? _request;
  Object? _error;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_request == null && _error == null) _load();
  }

  Future<void> _load() async {
    try {
      final request = await AppScope.of(
        context,
        listen: false,
      ).getBrewRequest(widget.requestId);
      if (!mounted) return;
      setState(() => _request = request);
      if (request?.status == BrewStatus.brewing) _startTicker();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '레시피',
          onPressed: () => context.go('/brew/${widget.requestId}'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('가이드 브루'),
      ),
      body: switch ((_request, _error)) {
        (_, final error?) => Center(child: Text('타이머를 열지 못했습니다: $error')),
        (null, null) => const Center(child: CircularProgressIndicator()),
        (final request?, null) => _TimerContent(
          request: request,
          onStart: _start,
        ),
      },
    );
  }

  Future<void> _start() async {
    final request = _request;
    if (request == null) return;
    final started = await AppScope.of(
      context,
      listen: false,
    ).startBrew(request);
    if (!started || !mounted) return;
    final refreshed = await AppScope.of(
      context,
      listen: false,
    ).getBrewRequest(request.id);
    if (!mounted) return;
    setState(() => _request = refreshed);
    _startTicker();
  }
}

class _TimerContent extends StatelessWidget {
  const _TimerContent({required this.request, required this.onStart});

  final BrewRequest request;
  final Future<void> Function() onStart;

  @override
  Widget build(BuildContext context) {
    if (request.status == BrewStatus.completed) {
      return Center(
        child: FilledButton(
          onPressed: () => context.go('/brew/${request.id}'),
          child: const Text('완료된 브루 보기'),
        ),
      );
    }
    final total = request.recommendedRecipe.brewTime;
    final finishAt = request.expectedFinishAt;
    final remaining = finishAt == null
        ? total
        : finishAt.difference(DateTime.now()).inSeconds.clamp(0, total);
    final elapsed = total - remaining;
    final progress = total == 0 ? 0.0 : elapsed / total;
    final completed = finishAt != null && remaining == 0;

    return SingleChildScrollView(
      child: PageFrame(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              request.beanSnapshot.name,
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              completed
                  ? '브루가 완료됐어요'
                  : finishAt == null
                  ? '준비가 되면 타이머를 시작하세요'
                  : _stageMessage(progress),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Center(
              child: SizedBox.square(
                dimension: 260,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: finishAt == null ? 0 : progress,
                      strokeWidth: 14,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            completed
                                ? Icons.check_circle_outline
                                : Icons.timer_outlined,
                            size: 36,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _clock(remaining),
                            style: Theme.of(context).textTheme.displayMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(completed ? '완료' : '남은 시간'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            RecipeMetrics(recipe: request.recommendedRecipe),
            const SizedBox(height: 20),
            _BrewSteps(progress: finishAt == null ? -1 : progress),
            const SizedBox(height: 24),
            if (finishAt == null)
              FilledButton.icon(
                onPressed: AppScope.of(context).isBusy ? null : onStart,
                icon: const Icon(Icons.play_arrow),
                label: const Text('타이머 시작'),
              )
            else if (completed)
              FilledButton.icon(
                onPressed: () => context.go('/brew/${request.id}/feedback'),
                icon: const Icon(Icons.rate_review_outlined),
                label: const Text('맛 피드백 남기기'),
              )
            else
              OutlinedButton(
                onPressed: () => context.go('/brew/${request.id}/feedback'),
                child: const Text('일찍 완료하고 피드백 남기기'),
              ),
          ],
        ),
      ),
    );
  }

  String _clock(int seconds) {
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return '$minutes:${remainder.toString().padLeft(2, '0')}';
  }

  String _stageMessage(double progress) {
    if (progress < 0.18) return '원두 전체가 젖도록 천천히 뜸을 들이세요.';
    if (progress < 0.68) return '원을 그리며 일정한 속도로 물을 부으세요.';
    return '마지막 물줄기를 마치고 충분히 빠지도록 기다리세요.';
  }
}

class _BrewSteps extends StatelessWidget {
  const _BrewSteps({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final active = progress < 0
        ? -1
        : progress < 0.18
        ? 0
        : progress < 0.68
        ? 1
        : progress < 1
        ? 2
        : 3;
    const steps = [
      ('뜸 들이기', '원두 전체를 고르게 적셔 주세요.'),
      ('본 추출', '일정한 속도로 나누어 부어 주세요.'),
      ('마무리', '드리퍼의 물이 모두 빠지도록 기다리세요.'),
    ];
    const stepIcons = [
      Icons.looks_one_outlined,
      Icons.looks_two_outlined,
      Icons.looks_3_outlined,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            for (var index = 0; index < steps.length; index++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: index < active
                      ? Theme.of(context).colorScheme.primary
                      : index == active
                      ? Theme.of(context).colorScheme.tertiary
                      : null,
                  foregroundColor: index <= active ? Colors.white : null,
                  child: Icon(index < active ? Icons.check : stepIcons[index]),
                ),
                title: Text(steps[index].$1),
                subtitle: Text(steps[index].$2),
              ),
          ],
        ),
      ),
    );
  }
}
