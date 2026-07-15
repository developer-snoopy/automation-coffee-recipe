import 'package:flutter/material.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../core/widgets/taste_radar.dart';
import '../../domain/models.dart';

class PreferencesPage extends StatelessWidget {
  const PreferencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return SingleChildScrollView(
      child: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final heading = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '맛 취향 프로필',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text('상황별 취향을 저장하고 브루할 때 간편하게 불러오세요.'),
                  ],
                );
                final action = FilledButton.icon(
                  onPressed: controller.isBusy
                      ? null
                      : () => _editProfile(context),
                  icon: const Icon(Icons.add),
                  label: const Text('프로필 추가'),
                );
                if (constraints.maxWidth < 560) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [heading, const SizedBox(height: 16), action],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: heading),
                    const SizedBox(width: 12),
                    action,
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            StreamBuilder<List<TasteProfile>>(
              stream: controller.tasteProfiles,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorState(error: snapshot.error!);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final profiles = snapshot.data!;
                if (profiles.isEmpty) {
                  return EmptyState(
                    icon: Icons.radar_outlined,
                    title: '취향 프로필이 없습니다',
                    message: '원하는 한 잔의 맛을 5개 축으로 만들어 보세요.',
                    action: FilledButton.icon(
                      onPressed: () => _editProfile(context),
                      icon: const Icon(Icons.add),
                      label: const Text('첫 프로필 만들기'),
                    ),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 880
                        ? 3
                        : constraints.maxWidth >= 560
                        ? 2
                        : 1;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 16) / columns;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        for (final profile in profiles)
                          SizedBox(
                            width: width,
                            child: _ProfileCard(
                              profile: profile,
                              onEdit: () => _editProfile(context, profile),
                              onDelete: () => _deleteProfile(context, profile),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editProfile(
    BuildContext context, [
    TasteProfile? profile,
  ]) async {
    final result = await showDialog<TasteProfile>(
      context: context,
      builder: (context) => _ProfileEditorDialog(profile: profile),
    );
    if (result == null || !context.mounted) return;
    final saved = await AppScope.of(
      context,
      listen: false,
    ).saveTasteProfile(result);
    if (saved && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('취향 프로필을 저장했습니다.')));
    }
  }

  Future<void> _deleteProfile(
    BuildContext context,
    TasteProfile profile,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('프로필 삭제'),
        content: Text('${profile.label} 프로필을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await AppScope.of(context, listen: false).deleteTasteProfile(profile.id);
    }
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.onEdit,
    required this.onDelete,
  });

  final TasteProfile profile;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    profile.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (profile.isDefault)
                  const Chip(
                    avatar: Icon(Icons.check_circle_outline, size: 16),
                    label: Text('기본'),
                    visualDensity: VisualDensity.compact,
                  ),
                PopupMenuButton<String>(
                  onSelected: (value) =>
                      value == 'edit' ? onEdit() : onDelete(),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('수정')),
                    PopupMenuItem(value: 'delete', child: Text('삭제')),
                  ],
                ),
              ],
            ),
            TasteRadar(taste: profile.taste, size: 220),
          ],
        ),
      ),
    );
  }
}

class _ProfileEditorDialog extends StatefulWidget {
  const _ProfileEditorDialog({this.profile});

  final TasteProfile? profile;

  @override
  State<_ProfileEditorDialog> createState() => _ProfileEditorDialogState();
}

class _ProfileEditorDialogState extends State<_ProfileEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late TasteVector _taste;
  late bool _isDefault;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.profile?.label);
    _taste = widget.profile?.taste ?? const TasteVector.neutral();
    _isDefault = widget.profile?.isDefault ?? false;
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: '닫기',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
          title: Text(widget.profile == null ? '취향 프로필 만들기' : '취향 프로필 수정'),
          actions: [
            TextButton(onPressed: _save, child: const Text('저장')),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _label,
                          autofocus: true,
                          decoration: const InputDecoration(
                            labelText: '프로필 이름',
                            hintText: '예: 산뜻한 아침',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? '이름을 입력하세요.'
                              : null,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          '원하는 맛',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        const Text('각 항목을 1점에서 5점 사이로 조절하세요.'),
                        const SizedBox(height: 16),
                        TasteEditor(
                          value: _taste,
                          onChanged: (value) => setState(() => _taste = value),
                        ),
                        const Divider(height: 36),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('기본 프로필로 사용'),
                          subtitle: const Text('새 브루를 시작할 때 자동으로 선택합니다.'),
                          value: _isDefault,
                          onChanged: (value) =>
                              setState(() => _isDefault = value),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _save,
                          child: const Text('프로필 저장'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final now = DateTime.now();
    Navigator.pop(
      context,
      TasteProfile(
        id: widget.profile?.id ?? '',
        label: _label.text.trim(),
        taste: _taste,
        isDefault: _isDefault,
        createdAt: widget.profile?.createdAt ?? now,
        updatedAt: now,
      ),
    );
  }
}
