import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../core/widgets/taste_radar.dart';
import '../../domain/models.dart';

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({required this.requestId, super.key});

  final String requestId;

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  BrewRequest? _request;
  Object? _error;
  QuickRating? _rating;
  var _followedExactly = true;
  var _includeDetailedTaste = false;
  BrewRecipe? _actualRecipe;
  TasteVector? _detailedTaste;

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
      setState(() {
        _request = request;
        _actualRecipe = request?.recommendedRecipe;
        _detailedTaste = request?.predictedTaste;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '타이머',
          onPressed: () => context.go('/brew/${widget.requestId}/timer'),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('맛 피드백'),
      ),
      body: switch ((_request, _error)) {
        (_, final error?) => Center(child: Text('피드백 화면을 열지 못했습니다: $error')),
        (null, null) => const Center(child: CircularProgressIndicator()),
        (final request?, null) =>
          request.feedback != null
              ? _AlreadySubmitted(request: request)
              : _form(request),
      },
    );
  }

  Widget _form(BrewRequest request) {
    final controller = AppScope.of(context);
    return SingleChildScrollView(
      child: PageFrame(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '한 잔은 어떠셨나요?',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(request.beanSnapshot.name, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _RatingButton(
                    selected: _rating == QuickRating.up,
                    icon: Icons.thumb_up_outlined,
                    label: '마음에 들어요',
                    onPressed: () => setState(() => _rating = QuickRating.up),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _RatingButton(
                    selected: _rating == QuickRating.down,
                    icon: Icons.thumb_down_outlined,
                    label: '아쉬워요',
                    onPressed: () => setState(() => _rating = QuickRating.down),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('추천 레시피대로 추출했어요'),
                    subtitle: const Text('다르게 추출했다면 실제 사용한 값을 알려 주세요.'),
                    value: _followedExactly,
                    onChanged: (value) =>
                        setState(() => _followedExactly = value),
                  ),
                  if (!_followedExactly) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: _ActualRecipeEditor(
                        recipe: _actualRecipe ?? request.recommendedRecipe,
                        onChanged: (recipe) =>
                            setState(() => _actualRecipe = recipe),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('상세 Taste Map도 남길게요'),
                    subtitle: const Text('선택 사항이며 공유 모델 학습에 큰 도움이 됩니다.'),
                    value: _includeDetailedTaste,
                    onChanged: (value) =>
                        setState(() => _includeDetailedTaste = value),
                  ),
                  if (_includeDetailedTaste) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: TasteEditor(
                        value: _detailedTaste ?? request.predictedTaste,
                        onChanged: (taste) =>
                            setState(() => _detailedTaste = taste),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: controller.isBusy ? null : () => _submit(request),
              icon: const Icon(Icons.send_outlined),
              label: Text(controller.isBusy ? '반영 중...' : '피드백 반영하기'),
            ),
            const SizedBox(height: 10),
            Text(
              '빠른 평가는 즉시 개인화에 반영되고, 상세 평가는 공유 모델의 다음 학습에 사용됩니다.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(BrewRequest request) async {
    final rating = _rating;
    if (rating == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('한 잔에 대한 빠른 평가를 선택하세요.')));
      return;
    }
    final submitted = await AppScope.of(context, listen: false).submitFeedback(
      request.id,
      BrewFeedback(
        quickRating: rating,
        followedRecipeExactly: _followedExactly,
        actualRecipeUsed: _followedExactly
            ? null
            : _actualRecipe ?? request.recommendedRecipe,
        detailedTaste: _includeDetailedTaste ? _detailedTaste : null,
        feedbackAt: DateTime.now(),
      ),
    );
    if (!submitted || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('피드백이 다음 추천에 반영됩니다.')));
    context.go('/');
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 92),
        backgroundColor: selected ? scheme.primaryContainer : null,
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 30),
          const SizedBox(height: 7),
          Text(label),
        ],
      ),
    );
  }
}

class _ActualRecipeEditor extends StatelessWidget {
  const _ActualRecipeEditor({required this.recipe, required this.onChanged});

  final BrewRecipe recipe;
  final ValueChanged<BrewRecipe> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('실제 사용한 레시피', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        _RecipeSlider(
          label: '원두 양',
          value: recipe.grindAmount,
          minimum: 12,
          maximum: 24,
          divisions: 24,
          suffix: 'g',
          onChanged: (value) => onChanged(recipe.copyWith(grindAmount: value)),
        ),
        _RecipeSlider(
          label: '물 온도',
          value: recipe.waterTemperature,
          minimum: 80,
          maximum: 96,
          divisions: 16,
          suffix: '°C',
          onChanged: (value) =>
              onChanged(recipe.copyWith(waterTemperature: value)),
        ),
        _RecipeSlider(
          label: '브루 시간',
          value: recipe.brewTime.toDouble(),
          minimum: 120,
          maximum: 300,
          divisions: 36,
          suffix: '초',
          onChanged: (value) =>
              onChanged(recipe.copyWith(brewTime: value.round())),
        ),
      ],
    );
  }
}

class _RecipeSlider extends StatelessWidget {
  const _RecipeSlider({
    required this.label,
    required this.value,
    required this.minimum,
    required this.maximum,
    required this.divisions,
    required this.suffix,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double minimum;
  final double maximum;
  final int divisions;
  final String suffix;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: minimum,
            max: maximum,
            divisions: divisions,
            label: '${value.toStringAsFixed(0)} $suffix',
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 64,
          child: Text(
            '${value.toStringAsFixed(0)} $suffix',
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

class _AlreadySubmitted extends StatelessWidget {
  const _AlreadySubmitted({required this.request});

  final BrewRequest request;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline, size: 64),
            const SizedBox(height: 18),
            Text(
              '이미 피드백을 반영했습니다.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go('/brew/${request.id}'),
              child: const Text('브루 기록 보기'),
            ),
          ],
        ),
      ),
    );
  }
}
