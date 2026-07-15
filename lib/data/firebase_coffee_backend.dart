import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/coffee_backend.dart';
import '../domain/models.dart';

class FirebaseCoffeeBackend implements CoffeeBackend {
  FirebaseCoffeeBackend({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    this.googleClientId,
    this.googleServerClientId,
    String functionRegion = 'us-central1',
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: functionRegion);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final String? googleClientId;
  final String? googleServerClientId;
  Future<void>? _googleInitialization;

  @override
  bool get isDemo => false;

  @override
  AppUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Stream<AppUser?> get authStateChanges {
    return _auth.authStateChanges().map(_mapUser);
  }

  @override
  Future<void> initialize() async {
    if (_auth.currentUser case final user?) await _ensureProfile(user);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureProfile(credential.user);
  }

  @override
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
    await _ensureProfile(credential.user, displayName: displayName.trim());
  }

  @override
  Future<void> signInWithProvider(SocialProvider socialProvider) async {
    final UserCredential credential;
    if (socialProvider == SocialProvider.google && !kIsWeb) {
      credential = await _signInWithNativeGoogle();
    } else {
      final AuthProvider provider = switch (socialProvider) {
        SocialProvider.google =>
          GoogleAuthProvider()
            ..addScope('email')
            ..setCustomParameters({'prompt': 'select_account'}),
        SocialProvider.apple =>
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
      };
      credential = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
    }
    await _ensureProfile(credential.user);
  }

  Future<UserCredential> _signInWithNativeGoogle() async {
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError('Google 로그인은 Android, iOS, Web에서 지원됩니다.');
    }
    if (googleServerClientId == null) {
      throw StateError(
        '모바일 Google 로그인을 위해 '
        'COFFEE_GOOGLE_SERVER_CLIENT_ID를 설정하세요.',
      );
    }
    _googleInitialization ??= GoogleSignIn.instance.initialize(
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? googleClientId
          : null,
      serverClientId: googleServerClientId,
    );
    await _googleInitialization;
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google ID 토큰을 받지 못했습니다.');
    }
    return _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb && _googleInitialization != null) {
      await GoogleSignIn.instance.signOut();
    }
  }

  @override
  Future<void> deleteAccount() async {
    await _functions.httpsCallable('deleteUserAccount').call<Object?>();
    await signOut();
  }

  @override
  Stream<List<CoffeeBean>> watchBeans() {
    return _userCollection('beans')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => CoffeeBean.fromMap(
                  document.id,
                  _normalizeMap(document.data()),
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<void> saveBean(CoffeeBean bean) async {
    final collection = _userCollection('beans');
    final reference = bean.id.isEmpty
        ? collection.doc()
        : collection.doc(bean.id);
    final data = bean.toMap()
      ..['createdAt'] = bean.id.isEmpty
          ? FieldValue.serverTimestamp()
          : bean.createdAt
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await reference.set(data, SetOptions(merge: true));
  }

  @override
  Future<void> deleteBean(String beanId) {
    return _userCollection('beans').doc(beanId).delete();
  }

  @override
  Stream<List<TasteProfile>> watchTasteProfiles() {
    return _userCollection('tastePreferences')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => TasteProfile.fromMap(
                  document.id,
                  _normalizeMap(document.data()),
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<void> saveTasteProfile(TasteProfile profile) async {
    final collection = _userCollection('tastePreferences');
    final reference = profile.id.isEmpty
        ? collection.doc()
        : collection.doc(profile.id);
    final batch = _firestore.batch();
    if (profile.isDefault) {
      final current = await collection
          .where('isDefault', isEqualTo: true)
          .get();
      for (final document in current.docs) {
        if (document.id != reference.id) {
          batch.update(document.reference, {
            'isDefault': false,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    }
    final data = profile.toMap()
      ..['createdAt'] = profile.id.isEmpty
          ? FieldValue.serverTimestamp()
          : profile.createdAt
      ..['updatedAt'] = FieldValue.serverTimestamp();
    batch.set(reference, data, SetOptions(merge: true));
    await batch.commit();
  }

  @override
  Future<void> deleteTasteProfile(String profileId) {
    return _userCollection('tastePreferences').doc(profileId).delete();
  }

  @override
  Stream<List<BrewRequest>> watchBrewRequests() {
    return _userCollection('brewRequests')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => BrewRequest.fromMap(
                  document.id,
                  _normalizeMap(document.data()),
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<BrewRequest?> getBrewRequest(String requestId) async {
    final snapshot = await _userCollection('brewRequests').doc(requestId).get();
    final data = snapshot.data();
    return data == null
        ? null
        : BrewRequest.fromMap(snapshot.id, _normalizeMap(data));
  }

  @override
  Future<String> createBrewRequest(BrewRequest request) async {
    final reference = _userCollection('brewRequests').doc();
    final data = request.toMap()
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['recommendedAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await reference.set(data);
    return reference.id;
  }

  @override
  Future<void> setBrewStatus(String requestId, BrewStatus status) {
    return _userCollection('brewRequests').doc(requestId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> startBrew(
    String requestId, {
    required DateTime startedAt,
    required DateTime expectedFinishAt,
  }) {
    return _userCollection('brewRequests').doc(requestId).update({
      'status': BrewStatus.brewing.name,
      'brewingStartedAt': Timestamp.fromDate(startedAt),
      'expectedFinishAt': Timestamp.fromDate(expectedFinishAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> submitFeedback(String requestId, BrewFeedback feedback) {
    final data = feedback.toMap()
      ..['feedbackAt'] = FieldValue.serverTimestamp()
      ..['status'] = BrewStatus.completed.name
      ..['updatedAt'] = FieldValue.serverTimestamp();
    return _userCollection('brewRequests').doc(requestId).update(data);
  }

  @override
  Future<GlobalModel?> loadGlobalModel() async {
    final snapshot = await _firestore.collection('models').doc('global').get();
    final data = snapshot.data();
    if (data == null) return null;
    final normalized = _normalizeMap(data);
    final payload = normalized['model'];
    return GlobalModel.fromMap(
      payload is Map
          ? {
              ...Map<String, Object?>.from(payload),
              'modelVersion':
                  normalized['modelVersion'] ?? normalized['version'],
            }
          : normalized,
    );
  }

  @override
  Future<PersonalizationState> loadPersonalization() async {
    final snapshot = await _userDocument
        .collection('personalization')
        .doc('current')
        .get();
    final data = snapshot.data();
    return data == null
        ? const PersonalizationState.empty()
        : PersonalizationState.fromMap(_normalizeMap(data));
  }

  CollectionReference<Map<String, dynamic>> _userCollection(String name) {
    return _userDocument.collection(name);
  }

  DocumentReference<Map<String, dynamic>> get _userDocument {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('로그인이 필요합니다.');
    return _firestore.collection('users').doc(uid);
  }

  Future<void> _ensureProfile(User? user, {String? displayName}) async {
    if (user == null) return;
    final reference = _firestore.collection('users').doc(user.uid);
    final snapshot = await reference.get();
    await reference.set({
      'displayName':
          displayName ??
          user.displayName ??
          user.email?.split('@').first ??
          '커피 애호가',
      'email': user.email ?? '',
      if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  AppUser? _mapUser(User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? user.email?.split('@').first ?? '커피 애호가',
      isAnonymous: user.isAnonymous,
    );
  }

  Map<String, Object?> _normalizeMap(Map<String, dynamic> source) {
    Object? normalize(Object? value) {
      if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
      if (value is Map) {
        return value.map(
          (key, item) => MapEntry(key.toString(), normalize(item)),
        );
      }
      if (value is List) return value.map(normalize).toList(growable: false);
      return value;
    }

    return Map<String, Object?>.from(normalize(source) as Map);
  }

  @override
  Future<void> dispose() async {}
}
