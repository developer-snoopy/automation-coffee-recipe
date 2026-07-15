import 'models.dart';

enum SocialProvider { google, apple }

abstract interface class CoffeeBackend {
  bool get isDemo;
  AppUser? get currentUser;
  Stream<AppUser?> get authStateChanges;

  Future<void> initialize();
  Future<void> signIn({required String email, required String password});
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  });
  Future<void> signInWithProvider(SocialProvider provider);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
  Future<void> deleteAccount();

  Stream<List<CoffeeBean>> watchBeans();
  Future<void> saveBean(CoffeeBean bean);
  Future<void> deleteBean(String beanId);

  Stream<List<TasteProfile>> watchTasteProfiles();
  Future<void> saveTasteProfile(TasteProfile profile);
  Future<void> deleteTasteProfile(String profileId);

  Stream<List<BrewRequest>> watchBrewRequests();
  Future<BrewRequest?> getBrewRequest(String requestId);
  Future<String> createBrewRequest(BrewRequest request);
  Future<void> startBrew(
    String requestId, {
    required DateTime startedAt,
    required DateTime expectedFinishAt,
  });
  Future<void> setBrewStatus(String requestId, BrewStatus status);
  Future<void> submitFeedback(String requestId, BrewFeedback feedback);

  Future<GlobalModel?> loadGlobalModel();
  Future<PersonalizationState> loadPersonalization();

  Future<void> dispose();
}
