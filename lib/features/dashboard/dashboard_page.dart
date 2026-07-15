import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../domain/models.dart';
import '../brew/brew_widgets.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return SingleChildScrollView(
      child: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${controller.user?.displayName ?? '커피 애호가'}님, 안녕하세요',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            const Text('오늘 원하는 맛에 맞는 한 잔을 찾아보세요.'),
            const SizedBox(height: 24),
            _NewBrewHero(onPressed: () => context.go('/brew/new')),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth >= 700
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: width,
                      child: _LibraryCard<CoffeeBean>(
                        title: '내 원두',
                        message: '저장한 원두를 관리하세요.',
                        icon: Icons.coffee_outlined,
                        stream: controller.beans,
                        onTap: () => context.go('/beans'),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _LibraryCard<TasteProfile>(
                        title: '취향 프로필',
                        message: '상황별 Taste Map을 불러오세요.',
                        icon: Icons.radar_outlined,
                        stream: controller.tasteProfiles,
                        onTap: () => context.go('/preferences'),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '최근 브루',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/history'),
                  child: const Text('전체 기록'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<BrewRequest>>(
              stream: controller.brewRequests,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorState(error: snapshot.error!);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final brews = snapshot.data!;
                if (brews.isEmpty) {
                  return EmptyState(
                    icon: Icons.local_cafe_outlined,
                    title: '아직 브루 기록이 없습니다',
                    message: '첫 레시피를 만들면 이곳에서 바로 다시 브루할 수 있어요.',
                    action: FilledButton(
                      onPressed: () => context.go('/brew/new'),
                      child: const Text('첫 레시피 만들기'),
                    ),
                  );
                }
                final active = brews
                    .where(
                      (brew) =>
                          brew.status == BrewStatus.recommended ||
                          brew.status == BrewStatus.brewing,
                    )
                    .firstOrNull;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (active != null) ...[
                      _ActiveBrewCard(brew: active),
                      const SizedBox(height: 16),
                    ],
                    for (final brew in brews.take(4))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RecentBrewTile(brew: brew),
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

class _NewBrewHero extends StatelessWidget {
  const _NewBrewHero({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.espresso, Color(0xFF6D4936)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Wrap(
          runSpacing: 20,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: AppTheme.crema,
                    size: 34,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '원두와 원하는 맛을 고르면\n맞춤 레시피를 찾아드려요.',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '모든 계산은 기기에서 실행되고, 피드백은 다음 추천에 반영됩니다.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.crema,
                foregroundColor: Colors.white,
              ),
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: const Text('새 브루 시작'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryCard<T> extends StatelessWidget {
  const _LibraryCard({
    required this.title,
    required this.message,
    required this.icon,
    required this.stream,
    required this.onTap,
  });

  final String title;
  final String message;
  final IconData icon;
  final Stream<List<T>> stream;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(child: Icon(icon)),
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
                    const SizedBox(height: 3),
                    Text(message),
                  ],
                ),
              ),
              StreamBuilder<List<T>>(
                stream: stream,
                builder: (context, snapshot) => Text(
                  '${snapshot.data?.length ?? '–'}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveBrewCard extends StatelessWidget {
  const _ActiveBrewCard({required this.brew});

  final BrewRequest brew;

  @override
  Widget build(BuildContext context) {
    final brewing = brew.status == BrewStatus.brewing;
    return Card(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(
              brewing ? Icons.timer_outlined : Icons.receipt_long_outlined,
              size: 34,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brewing ? '진행 중인 브루가 있어요' : '준비된 레시피가 있어요',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(brew.beanSnapshot.name),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => context.go(
                brewing ? '/brew/${brew.id}/timer' : '/brew/${brew.id}',
              ),
              child: Text(brewing ? '타이머 열기' : '레시피 보기'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentBrewTile extends StatelessWidget {
  const _RecentBrewTile({required this.brew});

  final BrewRequest brew;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/brew/${brew.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const CircleAvatar(child: Icon(Icons.local_cafe_outlined)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brew.beanSnapshot.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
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
