import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../core/widgets/taste_radar.dart';
import '../../domain/models.dart';

class NewBrewPage extends StatefulWidget {
  const NewBrewPage({super.key});

  @override
  State<NewBrewPage> createState() => _NewBrewPageState();
}

class _NewBrewPageState extends State<NewBrewPage> {
  String? _selectedBeanId;
  String? _selectedProfileId;
  TasteVector? _draftTaste;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '닫기',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.close),
        ),
        title: const Text('새 브루'),
      ),
      body: StreamBuilder<List<CoffeeBean>>(
        stream: controller.beans,
        builder: (context, beanSnapshot) {
          if (beanSnapshot.hasError) {
            return _LoadError(error: beanSnapshot.error!);
          }
          if (!beanSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<List<TasteProfile>>(
            stream: controller.tasteProfiles,
            builder: (context, profileSnapshot) {
              if (profileSnapshot.hasError) {
                return _LoadError(error: profileSnapshot.error!);
              }
              if (!profileSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return _content(
                context,
                beanSnapshot.data!,
                profileSnapshot.data!,
              );
            },
          );
        },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    List<CoffeeBean> beans,
    List<TasteProfile> profiles,
  ) {
    if (beans.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.coffee_outlined, size: 56),
              const SizedBox(height: 16),
              Text(
                '먼저 원두를 추가해 주세요.',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text('원두 특성은 레시피 예측의 핵심 입력입니다.'),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go('/beans'),
                child: const Text('원두 추가하기'),
              ),
            ],
          ),
        ),
      );
    }

    final bean = _selectedBean(beans);
    final profile = _selectedProfile(profiles);
    final taste = _draftTaste ?? profile?.taste ?? const TasteVector.neutral();
    return SingleChildScrollView(
      child: PageFrame(
        maxWidth: 980,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StepHeader(
              step: '1',
              title: '어떤 원두를 사용할까요?',
              message: '원산지, 가공 방식, 로스팅 정도까지 함께 반영합니다.',
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: DropdownButtonFormField<String>(
                  value: bean.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: '원두 선택',
                    prefixIcon: Icon(Icons.coffee_outlined),
                  ),
                  items: [
                    for (final item in beans)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          '${item.name} · ${item.origin}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _selectedBeanId = value),
                ),
              ),
            ),
            const SizedBox(height: 28),
            _StepHeader(
              step: '2',
              title: '어떤 맛을 원하세요?',
              message: '저장한 프로필을 불러오거나 이번 한 잔만 조절할 수 있어요.',
            ),
            const SizedBox(height: 16),
            if (profiles.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in profiles)
                    ChoiceChip(
                      label: Text(item.label),
                      selected: item.id == profile?.id,
                      avatar: item.isDefault
                          ? const Icon(Icons.star_outline, size: 18)
                          : null,
                      onSelected: (_) => setState(() {
                        _selectedProfileId = item.id;
                        _draftTaste = item.taste;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: TasteEditor(
                  value: taste,
                  onChanged: (value) => setState(() => _draftTaste = value),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: Theme.of(context).colorScheme.tertiary,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        '레시피는 기기에서 현재 공유 모델과 개인화 값을 사용해 계산합니다. '
                        '온도 80–96 °C, 원두 12–24 g, 시간 2–5분의 안전한 범위만 탐색합니다.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: AppScope.of(context).isBusy
                  ? null
                  : () => _generate(bean, taste),
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                AppScope.of(context).isBusy ? '레시피 계산 중...' : '맞춤 레시피 만들기',
              ),
            ),
          ],
        ),
      ),
    );
  }

  CoffeeBean _selectedBean(List<CoffeeBean> beans) {
    return beans.where((bean) => bean.id == _selectedBeanId).firstOrNull ??
        beans.first;
  }

  TasteProfile? _selectedProfile(List<TasteProfile> profiles) {
    return profiles
            .where((profile) => profile.id == _selectedProfileId)
            .firstOrNull ??
        profiles.where((profile) => profile.isDefault).firstOrNull ??
        profiles.firstOrNull;
  }

  Future<void> _generate(CoffeeBean bean, TasteVector taste) async {
    final requestId = await AppScope.of(
      context,
      listen: false,
    ).createRecommendation(bean: bean, target: taste);
    if (requestId != null && mounted) context.go('/brew/$requestId');
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.step,
    required this.title,
    required this.message,
  });

  final String step;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(radius: 16, child: Text(step)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(message),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text('데이터를 불러오지 못했습니다: $error'));
  }
}
