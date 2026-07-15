import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/coffee_backend.dart';
import '../domain/models.dart';

class LocalCoffeeBackend implements CoffeeBackend {
  LocalCoffeeBackend(this._preferences);

  final SharedPreferences _preferences;
  final _authController = StreamController<AppUser?>.broadcast();
  final _beansController = StreamController<List<CoffeeBean>>.broadcast();
  final _profilesController = StreamController<List<TasteProfile>>.broadcast();
  final _brewsController = StreamController<List<BrewRequest>>.broadcast();
  final _random = Random.secure();

  AppUser? _user;
  List<CoffeeBean> _beans = [];
  List<TasteProfile> _profiles = [];
  List<BrewRequest> _brews = [];
  PersonalizationState _personalization = const PersonalizationState.empty();

  @override
  bool get isDemo => true;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get authStateChanges => _authController.stream;

  @override
  Future<void> initialize() async {
    _beans = _decodeList(
      'demo.beans',
      (id, map) => CoffeeBean.fromMap(id, map),
    );
    _profiles = _decodeList(
      'demo.profiles',
      (id, map) => TasteProfile.fromMap(id, map),
    );
    _brews = _decodeList(
      'demo.brews',
      (id, map) => BrewRequest.fromMap(id, map),
    );
    final personalizationJson = _preferences.getString('demo.personalization');
    if (personalizationJson != null) {
      _personalization = PersonalizationState.fromMap(
        Map<String, Object?>.from(jsonDecode(personalizationJson) as Map),
      );
    }
    if (_preferences.getBool('demo.signedIn') ?? false) {
      _user = AppUser(
        id: 'local-demo-user',
        email: _preferences.getString('demo.email') ?? 'demo@local.app',
        displayName: _preferences.getString('demo.name') ?? '커피 애호가',
      );
      await _seedIfNeeded();
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (!email.contains('@') || password.length < 6) {
      throw ArgumentError('올바른 이메일과 6자 이상의 비밀번호를 입력하세요.');
    }
    await _setDemoUser(email: email, displayName: email.split('@').first);
  }

  @override
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    if (displayName.trim().isEmpty) {
      throw ArgumentError('표시 이름을 입력하세요.');
    }
    if (!email.contains('@') || password.length < 6) {
      throw ArgumentError('올바른 이메일과 6자 이상의 비밀번호를 입력하세요.');
    }
    await _setDemoUser(email: email, displayName: displayName.trim());
  }

  @override
  Future<void> signInWithProvider(SocialProvider provider) {
    return _setDemoUser(
      email: '${provider.name}@demo.local',
      displayName: '데모 사용자',
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (!email.contains('@')) throw ArgumentError('이메일을 확인하세요.');
  }

  Future<void> _setDemoUser({
    required String email,
    required String displayName,
  }) async {
    _user = AppUser(
      id: 'local-demo-user',
      email: email,
      displayName: displayName,
    );
    await _preferences.setBool('demo.signedIn', true);
    await _preferences.setString('demo.email', email);
    await _preferences.setString('demo.name', displayName);
    await _seedIfNeeded();
    _authController.add(_user);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    await _preferences.setBool('demo.signedIn', false);
    _authController.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    await Future.wait([
      _preferences.remove('demo.signedIn'),
      _preferences.remove('demo.email'),
      _preferences.remove('demo.name'),
      _preferences.remove('demo.beans'),
      _preferences.remove('demo.profiles'),
      _preferences.remove('demo.brews'),
      _preferences.remove('demo.personalization'),
    ]);
    _user = null;
    _beans = [];
    _profiles = [];
    _brews = [];
    _personalization = const PersonalizationState.empty();
    _beansController.add(const []);
    _profilesController.add(const []);
    _brewsController.add(const []);
    _authController.add(null);
  }

  @override
  Stream<List<CoffeeBean>> watchBeans() async* {
    yield List.unmodifiable(_beans);
    yield* _beansController.stream;
  }

  @override
  Future<void> saveBean(CoffeeBean bean) async {
    final now = DateTime.now();
    final saved = bean.copyWith(
      id: bean.id.isEmpty ? _id('bean') : bean.id,
      createdAt: bean.id.isEmpty ? now : bean.createdAt,
      updatedAt: now,
    );
    final index = _beans.indexWhere((item) => item.id == saved.id);
    if (index < 0) {
      _beans.add(saved);
    } else {
      _beans[index] = saved;
    }
    await _persist(
      'demo.beans',
      _beans,
      (item) => item.toMap(),
      (item) => item.id,
    );
    _beansController.add(List.unmodifiable(_beans));
  }

  @override
  Future<void> deleteBean(String beanId) async {
    _beans.removeWhere((item) => item.id == beanId);
    await _persist(
      'demo.beans',
      _beans,
      (item) => item.toMap(),
      (item) => item.id,
    );
    _beansController.add(List.unmodifiable(_beans));
  }

  @override
  Stream<List<TasteProfile>> watchTasteProfiles() async* {
    yield List.unmodifiable(_profiles);
    yield* _profilesController.stream;
  }

  @override
  Future<void> saveTasteProfile(TasteProfile profile) async {
    final now = DateTime.now();
    final id = profile.id.isEmpty ? _id('taste') : profile.id;
    if (profile.isDefault) {
      _profiles = _profiles
          .map((item) => item.copyWith(isDefault: item.id == id))
          .toList();
    }
    final saved = profile.copyWith(
      id: id,
      createdAt: profile.id.isEmpty ? now : profile.createdAt,
      updatedAt: now,
    );
    final index = _profiles.indexWhere((item) => item.id == saved.id);
    if (index < 0) {
      _profiles.add(saved);
    } else {
      _profiles[index] = saved;
    }
    await _persist(
      'demo.profiles',
      _profiles,
      (item) => item.toMap(),
      (item) => item.id,
    );
    _profilesController.add(List.unmodifiable(_profiles));
  }

  @override
  Future<void> deleteTasteProfile(String profileId) async {
    _profiles.removeWhere((item) => item.id == profileId);
    await _persist(
      'demo.profiles',
      _profiles,
      (item) => item.toMap(),
      (item) => item.id,
    );
    _profilesController.add(List.unmodifiable(_profiles));
  }

  @override
  Stream<List<BrewRequest>> watchBrewRequests() async* {
    yield _sortedBrews();
    yield* _brewsController.stream;
  }

  @override
  Future<BrewRequest?> getBrewRequest(String requestId) async {
    return _brews.where((item) => item.id == requestId).firstOrNull;
  }

  @override
  Future<String> createBrewRequest(BrewRequest request) async {
    final id = request.id.isEmpty ? _id('brew') : request.id;
    _brews.add(request.copyWith(id: id));
    await _saveBrews();
    _brewsController.add(_sortedBrews());
    return id;
  }

  @override
  Future<void> setBrewStatus(String requestId, BrewStatus status) async {
    final index = _brews.indexWhere((item) => item.id == requestId);
    if (index < 0) throw StateError('브루 기록을 찾을 수 없습니다.');
    _brews[index] = _brews[index].copyWith(status: status);
    await _saveBrews();
    _brewsController.add(_sortedBrews());
  }

  @override
  Future<void> startBrew(
    String requestId, {
    required DateTime startedAt,
    required DateTime expectedFinishAt,
  }) async {
    final index = _brews.indexWhere((item) => item.id == requestId);
    if (index < 0) throw StateError('브루 기록을 찾을 수 없습니다.');
    _brews[index] = _brews[index].copyWith(
      status: BrewStatus.brewing,
      brewingStartedAt: startedAt,
      expectedFinishAt: expectedFinishAt,
    );
    await _saveBrews();
    _brewsController.add(_sortedBrews());
  }

  @override
  Future<void> submitFeedback(String requestId, BrewFeedback feedback) async {
    final index = _brews.indexWhere((item) => item.id == requestId);
    if (index < 0) throw StateError('브루 기록을 찾을 수 없습니다.');
    if (_brews[index].feedback != null) {
      throw StateError('이미 피드백을 제출했습니다.');
    }
    final request = _brews[index];
    _brews[index] = request.copyWith(
      status: BrewStatus.completed,
      feedback: feedback,
    );
    _personalization = _updatedPersonalization(request, feedback);
    await Future.wait([_saveBrews(), _savePersonalization()]);
    _brewsController.add(_sortedBrews());
  }

  @override
  Future<GlobalModel?> loadGlobalModel() async => null;

  @override
  Future<PersonalizationState> loadPersonalization() async {
    return _personalization;
  }

  PersonalizationState _updatedPersonalization(
    BrewRequest request,
    BrewFeedback feedback,
  ) {
    final old = _personalization;
    var offset = old.offset;
    if (feedback.detailedTaste case final actual?) {
      final residual = TasteVector(
        balance: actual.balance - request.predictedTaste.balance,
        aftertaste: actual.aftertaste - request.predictedTaste.aftertaste,
        sweet: actual.sweet - request.predictedTaste.sweet,
        acidity: actual.acidity - request.predictedTaste.acidity,
        body: actual.body - request.predictedTaste.body,
      );
      final weight = 1 / (6 + old.detailedFeedbackCount);
      double update(double previous, double residual) {
        return (previous + weight * residual).clamp(-1.5, 1.5);
      }

      offset = TasteVector(
        balance: update(offset.balance, residual.balance),
        aftertaste: update(offset.aftertaste, residual.aftertaste),
        sweet: update(offset.sweet, residual.sweet),
        acidity: update(offset.acidity, residual.acidity),
        body: update(offset.body, residual.body),
      );
    }
    return PersonalizationState(
      offset: offset,
      feedbackCount: old.feedbackCount + 1,
      detailedFeedbackCount:
          old.detailedFeedbackCount + (feedback.detailedTaste == null ? 0 : 1),
      acceptanceAlpha:
          old.acceptanceAlpha +
          (feedback.quickRating == QuickRating.up ? 1 : 0),
      acceptanceBeta:
          old.acceptanceBeta +
          (feedback.quickRating == QuickRating.down ? 1 : 0),
    );
  }

  Future<void> _seedIfNeeded() async {
    final now = DateTime.now();
    if (_beans.isEmpty) {
      _beans = [
        CoffeeBean(
          id: 'demo-ethiopia',
          name: '에티오피아 구지',
          origin: 'Ethiopia Guji',
          variety: 'Heirloom',
          processingMethod: 'natural',
          roastLevel: 'medium-light',
          roastDate: now.subtract(const Duration(days: 9)),
          createdAt: now,
          updatedAt: now,
        ),
        CoffeeBean(
          id: 'demo-colombia',
          name: '콜롬비아 우일라',
          origin: 'Colombia Huila',
          variety: 'Caturra',
          processingMethod: 'washed',
          roastLevel: 'medium',
          roastDate: now.subtract(const Duration(days: 14)),
          createdAt: now,
          updatedAt: now,
        ),
      ];
      await _persist(
        'demo.beans',
        _beans,
        (item) => item.toMap(),
        (item) => item.id,
      );
    }
    if (_profiles.isEmpty) {
      _profiles = [
        TasteProfile(
          id: 'demo-balanced',
          label: '균형 잡힌 한 잔',
          taste: const TasteVector(
            balance: 4.5,
            aftertaste: 4,
            sweet: 4,
            acidity: 3,
            body: 3.5,
          ),
          isDefault: true,
          createdAt: now,
          updatedAt: now,
        ),
      ];
      await _persist(
        'demo.profiles',
        _profiles,
        (item) => item.toMap(),
        (item) => item.id,
      );
    }
    _beansController.add(List.unmodifiable(_beans));
    _profilesController.add(List.unmodifiable(_profiles));
  }

  List<T> _decodeList<T>(
    String key,
    T Function(String id, Map<String, Object?> map) decode,
  ) {
    final stored = _preferences.getString(key);
    if (stored == null) return [];
    final values = jsonDecode(stored) as List;
    return values.map((value) {
      final map = Map<String, Object?>.from(value as Map);
      return decode(map.remove('id') as String, map);
    }).toList();
  }

  Future<void> _persist<T>(
    String key,
    List<T> values,
    Map<String, Object?> Function(T value) encode,
    String Function(T value) id,
  ) {
    final serializable = values
        .map((value) => {'id': id(value), ...encode(value)})
        .toList();
    return _preferences.setString(key, jsonEncode(serializable));
  }

  Future<void> _saveBrews() {
    return _persist(
      'demo.brews',
      _brews,
      (item) => item.toMap(),
      (item) => item.id,
    );
  }

  Future<void> _savePersonalization() {
    return _preferences.setString(
      'demo.personalization',
      jsonEncode({
        'offset': _personalization.offset.toMap(),
        'feedbackCount': _personalization.feedbackCount,
        'detailedFeedbackCount': _personalization.detailedFeedbackCount,
        'acceptanceAlpha': _personalization.acceptanceAlpha,
        'acceptanceBeta': _personalization.acceptanceBeta,
      }),
    );
  }

  List<BrewRequest> _sortedBrews() {
    final sorted = List<BrewRequest>.of(_brews)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(sorted);
  }

  String _id(String prefix) {
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 20)}';
  }

  @override
  Future<void> dispose() async {
    await Future.wait([
      _authController.close(),
      _beansController.close(),
      _profilesController.close(),
      _brewsController.close(),
    ]);
  }
}
