import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../domain/models.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final user = controller.user;
    return SingleChildScrollView(
      child: PageFrame(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '계정 및 앱 설정',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      child: Text(
                        (user?.displayName.isNotEmpty ?? false)
                            ? user!.displayName.characters.first
                            : 'B',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? 'BrewMate 사용자',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 3),
                          Text(user?.email ?? ''),
                        ],
                      ),
                    ),
                    if (controller.isDemo) const Chip(label: Text('로컬 데모')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FutureBuilder<PersonalizationState>(
              future: controller.getPersonalization(),
              builder: (context, snapshot) {
                final state = snapshot.data;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '개인화 학습 상태',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 14),
                        _SettingRow(
                          icon: Icons.feedback_outlined,
                          label: '반영된 피드백',
                          value: state == null
                              ? '불러오는 중'
                              : '${state.feedbackCount}회',
                        ),
                        _SettingRow(
                          icon: Icons.radar_outlined,
                          label: '상세 Taste Map',
                          value: state == null
                              ? '불러오는 중'
                              : '${state.detailedFeedbackCount}회',
                        ),
                        _SettingRow(
                          icon: Icons.thumb_up_outlined,
                          label: '베이지안 만족도',
                          value: state == null
                              ? '불러오는 중'
                              : '${(state.acceptanceRate * 100).round()}%',
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '데이터 사용 원칙',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      '원두, 취향, 브루 및 피드백 데이터는 계정별 Firestore 경로에 저장됩니다. '
                      '추천 계산은 기기에서 실행되며, 완료된 상세 피드백만 익명화된 공유 모델 '
                      '학습 샘플로 사용됩니다.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => context.push('/terms'),
                  child: const Text('서비스 이용약관'),
                ),
                TextButton(
                  onPressed: () => context.push('/privacy'),
                  child: const Text('개인정보 처리방침'),
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: controller.isBusy
                  ? null
                  : () => _confirmSignOut(context),
              icon: const Icon(Icons.logout),
              label: const Text('로그아웃'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: controller.isBusy
                  ? null
                  : () => _confirmDeleteAccount(context),
              icon: const Icon(Icons.delete_forever_outlined),
              label: const Text('계정 및 데이터 삭제'),
            ),
            const SizedBox(height: 16),
            Text(
              'BrewMate 1.0.0',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('로그아웃'),
        content: const Text('이 기기에서 로그아웃할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await AppScope.of(context, listen: false).signOut();
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('계정을 영구 삭제할까요?'),
        content: const Text(
          '저장한 원두, Taste Map, 브루 기록, 피드백과 개인화 데이터가 '
          '모두 삭제되며 복구할 수 없습니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('영구 삭제'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await AppScope.of(context, listen: false).deleteAccount();
    }
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
