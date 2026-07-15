import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_recipe/data/local_coffee_backend.dart';
import 'package:coffee_recipe/domain/coffee_backend.dart';
import 'package:coffee_recipe/main.dart';
import 'package:coffee_recipe/services/brew_notification_service.dart';
import 'package:coffee_recipe/state/app_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('demo user can sign in and reach the dashboard', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await _controller();
    await tester.pumpWidget(BrewMateApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('다시 만나 반가워요'), findsOneWidget);
    await tester.tap(find.text('데모 계정으로 시작'));
    await tester.pumpAndSettle();

    expect(find.textContaining('님, 안녕하세요'), findsOneWidget);
    expect(find.text('새 브루 시작'), findsOneWidget);
  });

  testWidgets('privacy policy is available without signing in', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await _controller();
    await tester.pumpWidget(BrewMateApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('개인정보 처리방침'));
    await tester.pumpAndSettle();

    expect(find.text('BrewMate 개인정보 처리방침'), findsOneWidget);
    expect(find.text('5. 보유 기간과 삭제'), findsOneWidget);
  });

  testWidgets('demo brew completes the recipe and feedback flow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await _controller(signedIn: true);
    await tester.pumpWidget(BrewMateApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('새 브루 시작'));
    await tester.pumpAndSettle();
    expect(find.text('어떤 원두를 사용할까요?'), findsOneWidget);

    final recommend = find.text('맞춤 레시피 만들기');
    await tester.scrollUntilVisible(recommend, 350);
    await tester.tap(recommend);
    await tester.pumpAndSettle();
    expect(find.text('맞춤 레시피'), findsOneWidget);

    final start = find.text('가이드 브루 시작');
    await tester.scrollUntilVisible(start, 350);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text('가이드 브루'), findsOneWidget);

    final finishEarly = find.text('일찍 완료하고 피드백 남기기');
    await tester.scrollUntilVisible(finishEarly, 350);
    await tester.tap(finishEarly);
    await tester.pumpAndSettle();
    expect(find.text('한 잔은 어떠셨나요?'), findsOneWidget);

    await tester.tap(find.text('마음에 들어요'));
    final submit = find.text('피드백 반영하기');
    await tester.scrollUntilVisible(submit, 350);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.textContaining('님, 안녕하세요'), findsOneWidget);
    expect(find.text('피드백 완료'), findsWidgets);

    await tester.tap(find.text('기록'));
    await tester.pumpAndSettle();
    expect(find.text('전체 기록'), findsOneWidget);
    await tester.tap(find.text('설정'));
    await tester.pumpAndSettle();
    expect(find.text('개인화 학습 상태'), findsOneWidget);
  });

  testWidgets('bean and taste profile editors fit a mobile screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await _controller(signedIn: true);
    await tester.pumpWidget(BrewMateApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('원두'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('원두 추가'));
    await tester.pumpAndSettle();
    expect(find.text('원산지'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('취향'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('프로필 추가'));
    await tester.pumpAndSettle();
    expect(find.text('취향 프로필 만들기'), findsOneWidget);
    expect(find.text('원하는 맛'), findsOneWidget);
  });
}

Future<AppController> _controller({bool signedIn = false}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final controller = AppController(
    backend: LocalCoffeeBackend(preferences),
    notificationService: _NoopNotificationService(),
  );
  await controller.initialize();
  if (signedIn) {
    await controller.signInWithProvider(SocialProvider.google);
  }
  return controller;
}

class _NoopNotificationService extends BrewNotificationService {
  @override
  Stream<String> get routes => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> scheduleCompletion({
    required String brewId,
    required Duration duration,
  }) async {}

  @override
  Future<void> cancel(String brewId) async {}
}
