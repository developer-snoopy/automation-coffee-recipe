import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/app_scope.dart';
import '../../core/widgets/page_frame.dart';
import '../../domain/models.dart';

class BeansPage extends StatelessWidget {
  const BeansPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return SingleChildScrollView(
      child: PageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PageHeader(
              title: '내 원두',
              subtitle: '한 번 저장한 원두는 다음 브루에서 바로 선택할 수 있어요.',
              action: FilledButton.icon(
                onPressed: controller.isBusy ? null : () => _editBean(context),
                icon: const Icon(Icons.add),
                label: const Text('원두 추가'),
              ),
            ),
            const SizedBox(height: 24),
            StreamBuilder<List<CoffeeBean>>(
              stream: controller.beans,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorState(error: snapshot.error!);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final beans = snapshot.data!;
                if (beans.isEmpty) {
                  return EmptyState(
                    icon: Icons.coffee_outlined,
                    title: '저장한 원두가 없습니다',
                    message: '첫 원두를 추가하면 특성에 맞는 레시피를 만들 수 있어요.',
                    action: FilledButton.icon(
                      onPressed: () => _editBean(context),
                      icon: const Icon(Icons.add),
                      label: const Text('첫 원두 추가'),
                    ),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 900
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
                        for (final bean in beans)
                          SizedBox(
                            width: width,
                            child: _BeanCard(
                              bean: bean,
                              onEdit: () => _editBean(context, bean),
                              onDelete: () => _deleteBean(context, bean),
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

  Future<void> _editBean(BuildContext context, [CoffeeBean? bean]) async {
    final result = await showDialog<CoffeeBean>(
      context: context,
      builder: (context) => _BeanEditorDialog(bean: bean),
    );
    if (result == null || !context.mounted) return;
    final saved = await AppScope.of(context, listen: false).saveBean(result);
    if (saved && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('원두를 저장했습니다.')));
    }
  }

  Future<void> _deleteBean(BuildContext context, CoffeeBean bean) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('원두 삭제'),
        content: Text('${bean.name}을(를) 삭제할까요?\n과거 브루 기록은 유지됩니다.'),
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
    if (confirmed != true || !context.mounted) return;
    await AppScope.of(context, listen: false).deleteBean(bean.id);
  }
}

class _BeanCard extends StatelessWidget {
  const _BeanCard({
    required this.bean,
    required this.onEdit,
    required this.onDelete,
  });

  final CoffeeBean bean;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final age = DateTime.now().difference(bean.roastDate).inDays;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.secondaryContainer,
                  child: const Icon(Icons.coffee),
                ),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: '원두 메뉴',
                  onSelected: (value) =>
                      value == 'edit' ? onEdit() : onDelete(),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('수정')),
                    PopupMenuItem(value: 'delete', child: Text('삭제')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              bean.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('${bean.origin} · ${bean.variety}'),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(_roastLabel(bean.roastLevel))),
                Chip(label: Text(_processLabel(bean.processingMethod))),
                Chip(label: Text('로스팅 ${age < 0 ? 0 : age}일')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BeanEditorDialog extends StatefulWidget {
  const _BeanEditorDialog({this.bean});

  final CoffeeBean? bean;

  @override
  State<_BeanEditorDialog> createState() => _BeanEditorDialogState();
}

class _BeanEditorDialogState extends State<_BeanEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _origin;
  late final TextEditingController _variety;
  late String _process;
  late String _roast;
  late DateTime _roastDate;

  @override
  void initState() {
    super.initState();
    final bean = widget.bean;
    _name = TextEditingController(text: bean?.name);
    _origin = TextEditingController(text: bean?.origin);
    _variety = TextEditingController(text: bean?.variety);
    _process = bean?.processingMethod ?? 'washed';
    _roast = bean?.roastLevel ?? 'medium';
    _roastDate = bean?.roastDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _name.dispose();
    _origin.dispose();
    _variety.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.bean == null ? '원두 추가' : '원두 수정'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: '원두 이름'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _origin,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: '원산지',
                    hintText: '예: Ethiopia Guji',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _variety,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: '품종',
                    hintText: '예: Heirloom',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _process,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: '가공 방식'),
                        items: const [
                          DropdownMenuItem(value: 'washed', child: Text('워시드')),
                          DropdownMenuItem(
                            value: 'natural',
                            child: Text('내추럴'),
                          ),
                          DropdownMenuItem(value: 'honey', child: Text('허니')),
                          DropdownMenuItem(
                            value: 'anaerobic',
                            child: Text('무산소'),
                          ),
                        ],
                        onChanged: (value) => setState(() => _process = value!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _roast,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: '로스팅'),
                        items: const [
                          DropdownMenuItem(value: 'light', child: Text('라이트')),
                          DropdownMenuItem(
                            value: 'medium-light',
                            child: Text('미디엄 라이트'),
                          ),
                          DropdownMenuItem(value: 'medium', child: Text('미디엄')),
                          DropdownMenuItem(
                            value: 'medium-dark',
                            child: Text('미디엄 다크'),
                          ),
                          DropdownMenuItem(value: 'dark', child: Text('다크')),
                        ],
                        onChanged: (value) => setState(() => _roast = value!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('로스팅 날짜'),
                  subtitle: Text(DateFormat('yyyy.MM.dd').format(_roastDate)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pickDate,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(onPressed: _save, child: const Text('저장')),
      ],
    );
  }

  String? _required(String? value) {
    return value == null || value.trim().isEmpty ? '필수 입력입니다.' : null;
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _roastDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (selected != null) setState(() => _roastDate = selected);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final now = DateTime.now();
    Navigator.pop(
      context,
      CoffeeBean(
        id: widget.bean?.id ?? '',
        name: _name.text.trim(),
        origin: _origin.text.trim(),
        variety: _variety.text.trim(),
        processingMethod: _process,
        roastLevel: _roast,
        roastDate: _roastDate,
        createdAt: widget.bean?.createdAt ?? now,
        updatedAt: now,
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.action,
  });

  final String title;
  final String subtitle;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(subtitle),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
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
    );
  }
}

String _roastLabel(String value) => switch (value) {
  'light' => '라이트',
  'medium-light' => '미디엄 라이트',
  'medium-dark' => '미디엄 다크',
  'dark' => '다크',
  _ => '미디엄',
};

String _processLabel(String value) => switch (value) {
  'natural' => '내추럴',
  'honey' => '허니',
  'anaerobic' => '무산소',
  _ => '워시드',
};
