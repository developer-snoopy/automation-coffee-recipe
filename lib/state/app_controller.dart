import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/coffee_backend.dart';
import '../domain/models.dart';
import '../services/brew_notification_service.dart';
import '../services/recommendation_engine.dart';

class AppController extends ChangeNotifier {
  AppController({
    required CoffeeBackend backend,
    RecommendationEngine recommendationEngine = const RecommendationEngine(),
    BrewNotificationService? notificationService,
  }) : _backend = backend,
       _recommendationEngine = recommendationEngine,
       _notificationService = notificationService ?? BrewNotificationService();

  final CoffeeBackend _backend;
  final RecommendationEngine _recommendationEngine;
  final BrewNotificationService _notificationService;

  StreamSubscription<AppUser?>? _authSubscription;
  AppUser? _user;
  bool _busy = false;
  String? _errorMessage;
  GlobalModel? _cachedModel;
  DateTime? _modelLoadedAt;

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isBusy => _busy;
  bool get isDemo => _backend.isDemo;
  String? get errorMessage => _errorMessage;

  Stream<List<CoffeeBean>> get beans => _backend.watchBeans();
  Stream<List<TasteProfile>> get tasteProfiles => _backend.watchTasteProfiles();
  Stream<List<BrewRequest>> get brewRequests => _backend.watchBrewRequests();
  Stream<String> get notificationRoutes => _notificationService.routes;

  Future<void> initialize() async {
    await _backend.initialize();
    _user = _backend.currentUser;
    _authSubscription = _backend.authStateChanges.listen((user) {
      _user = user;
      _cachedModel = null;
      _modelLoadedAt = null;
      notifyListeners();
    });
    await _notificationService.initialize();
  }

  Future<bool> signIn({required String email, required String password}) {
    return _run(() => _backend.signIn(email: email, password: password));
  }

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
  }) {
    return _run(
      () => _backend.register(
        displayName: displayName,
        email: email,
        password: password,
      ),
    );
  }

  Future<bool> signInWithProvider(SocialProvider provider) {
    return _run(() => _backend.signInWithProvider(provider));
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _backend.sendPasswordReset(email));
  }

  Future<void> signOut() async {
    await _run(_backend.signOut);
  }

  Future<bool> deleteAccount() {
    return _run(_backend.deleteAccount);
  }

  Future<bool> saveBean(CoffeeBean bean) {
    return _run(() => _backend.saveBean(bean));
  }

  Future<bool> deleteBean(String id) {
    return _run(() => _backend.deleteBean(id));
  }

  Future<bool> saveTasteProfile(TasteProfile profile) {
    return _run(() => _backend.saveTasteProfile(profile));
  }

  Future<bool> deleteTasteProfile(String id) {
    return _run(() => _backend.deleteTasteProfile(id));
  }

  Future<String?> createRecommendation({
    required CoffeeBean bean,
    required TasteVector target,
  }) async {
    _setBusy(true);
    try {
      final modelFuture = _loadGlobalModel();
      final personalizationFuture = _backend.loadPersonalization();
      final recommendation = _recommendationEngine.recommend(
        bean: bean,
        target: target,
        globalModel: await modelFuture,
        personalization: await personalizationFuture,
      );
      final now = DateTime.now();
      final request = BrewRequest(
        id: '',
        beanId: bean.id,
        beanSnapshot: bean,
        tastePreferenceSnapshot: target,
        status: BrewStatus.recommended,
        modelVersion: recommendation.modelVersion,
        recommendedRecipe: recommendation.recipe,
        predictedTaste: recommendation.predictedTaste,
        predictionUncertainty: recommendation.uncertainty,
        createdAt: now,
        recommendedAt: now,
      );
      return await _backend.createBrewRequest(request);
    } catch (error) {
      _setError(_friendlyMessage(error));
      return null;
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> repeatBrew(BrewRequest request) {
    return createRecommendation(
      bean: request.beanSnapshot,
      target: request.tastePreferenceSnapshot,
    );
  }

  Future<BrewRequest?> getBrewRequest(String requestId) {
    return _backend.getBrewRequest(requestId);
  }

  Future<bool> startBrew(BrewRequest request) async {
    final startedAt = DateTime.now();
    final expectedFinishAt = startedAt.add(
      Duration(seconds: request.recommendedRecipe.brewTime),
    );
    final updated = await _run(
      () => _backend.startBrew(
        request.id,
        startedAt: startedAt,
        expectedFinishAt: expectedFinishAt,
      ),
    );
    if (!updated) return false;
    try {
      await _notificationService.requestPermission();
      await _notificationService.scheduleCompletion(
        brewId: request.id,
        duration: Duration(seconds: request.recommendedRecipe.brewTime),
      );
    } catch (error) {
      _setError('브루는 시작됐지만 완료 알림을 예약하지 못했습니다: $error');
    }
    return true;
  }

  Future<bool> submitFeedback(String requestId, BrewFeedback feedback) async {
    final submitted = await _run(
      () => _backend.submitFeedback(requestId, feedback),
    );
    if (submitted) await _notificationService.cancel(requestId);
    return submitted;
  }

  Future<PersonalizationState> getPersonalization() {
    return _backend.loadPersonalization();
  }

  Future<GlobalModel?> _loadGlobalModel() async {
    final loadedAt = _modelLoadedAt;
    if (loadedAt != null &&
        DateTime.now().difference(loadedAt) < const Duration(minutes: 15)) {
      return _cachedModel;
    }
    _cachedModel = await _backend.loadGlobalModel();
    _modelLoadedAt = DateTime.now();
    return _cachedModel;
  }

  Future<bool> _run(Future<void> Function() operation) async {
    _setBusy(true);
    try {
      await operation();
      return true;
    } catch (error) {
      _setError(_friendlyMessage(error));
      return false;
    } finally {
      _setBusy(false);
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void _setBusy(bool value) {
    if (_busy == value) return;
    _busy = value;
    notifyListeners();
  }

  void _setError(String value) {
    _errorMessage = value;
    notifyListeners();
  }

  String _friendlyMessage(Object error) {
    final message = error.toString().replaceFirst(
      RegExp(r'^(Exception|ArgumentError|StateError):\s*'),
      '',
    );
    return message.isEmpty ? '요청을 처리하지 못했습니다.' : message;
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    unawaited(_backend.dispose());
    unawaited(_notificationService.dispose());
    super.dispose();
  }
}
