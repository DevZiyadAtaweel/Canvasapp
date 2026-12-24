import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:moftahak/features/child%20analysis/model/all_drawings_model.dart';
import 'package:moftahak/features/home/model/child_model.dart';
import 'package:moftahak/features/home/model/user_model.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit() : super(HomeInitial());

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot>? _userSub;
  StreamSubscription<QuerySnapshot>? _childrenSub;
  UserModel? _currentUser;
  List<ChildModel> _children = [];
  String? _selectedChildId;
  List<AllDrawingsModel> _lastDrawings = [];
  String? _listeningUid;
  String? _warningMessage;

  static bool _isPermissionDenied(Object error) =>
      error is FirebaseException && error.code == 'permission-denied';

  static const _permissionDeniedMessage =
      'لا تملك صلاحية الوصول إلى بياناتك. تحقق من قواعد Firestore أو سجّل الدخول من جديد';

  void startUserListener() {
    _authSub ??= _auth.authStateChanges().listen(
      (user) {
        if (user?.uid == _listeningUid) return;
        _attachUserListeners(user);
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('HomeCubit authStateChanges error: $error');
        if (isClosed) return;
        emit(HomeError(_permissionDeniedMessage));
      },
    );
    // Attach immediately for the already-restored session; the dedupe in
    // the auth listener prevents a second attach for the same uid.
    _attachUserListeners(_auth.currentUser);
  }

  Future<void> _cancelUserListeners() async {
    await _userSub?.cancel();
    await _childrenSub?.cancel();
    _userSub = null;
    _childrenSub = null;
  }

  void _attachUserListeners(User? user) {
    unawaited(_cancelUserListeners());
    _currentUser = null;
    _children = [];
    _selectedChildId = null;
    _lastDrawings = [];
    _warningMessage = null;

    final uid = user?.uid.trim();
    _listeningUid = (uid == null || uid.isEmpty) ? null : uid;
    if (_listeningUid == null) {
      if (!isClosed) emit(HomeError("لا يوجد مستخدم مسجل دخول"));
      return;
    }
    final validUid = _listeningUid!;
    if (!isClosed) emit(HomeLoading());

    final docRef = _firestore.collection('users').doc(validUid);

    _userSub = docRef.snapshots().listen(
      (snapshot) {
        if (isClosed || _listeningUid != validUid) return;
        if (!snapshot.exists) {
          debugPrint("User document does not exist for UID: $validUid");
          emit(HomeError("بيانات المستخدم غير موجودة"));
          return;
        }

        final data = snapshot.data();
        if (data == null) {
          debugPrint("User document has no data for UID: $validUid");
          emit(HomeError("بيانات المستخدم غير موجودة"));
          return;
        }
        _currentUser = UserModel.fromMap(data, snapshot.id);

        _emitSuccess();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('HomeCubit user listener error: $error');
        if (isClosed || _listeningUid != validUid) return;
        _warningMessage = _isPermissionDenied(error)
            ? _permissionDeniedMessage
            : "فشل في جلب بيانات المستخدم";
        if (_currentUser != null) {
          _emitSuccess(isDrawingsLoading: false);
        } else {
          emit(HomeError(_warningMessage!));
        }
      },
    );
    _childrenSub = docRef
        .collection('children')
        .orderBy('name')
        .snapshots()
        .listen(
          (snapshot) async {
            if (isClosed || _listeningUid != validUid) return;
            try {
              _warningMessage = null;
              _children = snapshot.docs
                  .map((doc) => ChildModel.fromMap(doc.id, doc.data()))
                  .toList();

              if (_children.isNotEmpty && _selectedChildId == null) {
                _selectedChildId = _children.first.id;
              } else if (_children.isEmpty) {
                _selectedChildId = null;
                _lastDrawings = [];
                _emitSuccess(isDrawingsLoading: false);
                return;
              }

              // ✅ اعرض الهوم مباشرة مع الأطفال + (رسومات قيد التحميل)
              _emitSuccess(isDrawingsLoading: true);

              // ✅ بعدها حمّل الرسومات
              await _loadLastDrawingsForSelectedChild();
            } catch (e) {
              debugPrint('HomeCubit children listener error: $e');
              if (isClosed || _listeningUid != validUid) return;
              _children = [];
              _selectedChildId = null;
              _lastDrawings = [];
              _warningMessage = _isPermissionDenied(e)
                  ? _permissionDeniedMessage
                  : "فشل في جلب بيانات الأطفال";
              if (_currentUser != null) {
                _emitSuccess(isDrawingsLoading: false);
              } else {
                emit(HomeError(_warningMessage!));
              }
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('HomeCubit children listener error: $error');
            if (isClosed || _listeningUid != validUid) return;
            _warningMessage = _isPermissionDenied(error)
                ? _permissionDeniedMessage
                : "فشل في جلب بيانات الأطفال";
            if (_currentUser != null) {
              _emitSuccess(isDrawingsLoading: false);
            } else {
              emit(HomeError(_warningMessage!));
            }
          },
        );
  }

  void _emitSuccess({bool? isDrawingsLoading}) {
    if (_currentUser == null) return;
    emit(
      HomeSuccess(
        user: _currentUser!,
        children: _children,
        selectedChildId: _selectedChildId,
        lastDrawings: _lastDrawings,
        isDrawingsLoading: isDrawingsLoading ?? false,
        warningMessage: _warningMessage,
      ),
    );
  }

  Future<void> selectChild(String childId) async {
    _selectedChildId = childId;
    await _loadLastDrawingsForSelectedChild();
  }

  String getFirstName(String fullName) {
    if (fullName.trim().isEmpty) return '';

    final parts = fullName.trim().split(' ');

    // يرجع أول جزء مش فاضي (لو في مسافات زيادة)
    return parts.firstWhere((p) => p.trim().isNotEmpty, orElse: () => '');
  }

  String getLastName(String fullName) {
    if (fullName.trim().isEmpty) return '';

    final parts = fullName.trim().split(' ');

    // يرجع آخر جزء مش فاضي (لو في مسافات زيادة)
    return parts.lastWhere((p) => p.trim().isNotEmpty, orElse: () => '');
  }

  Future<void> _loadLastDrawingsForSelectedChild() async {
    final uid = _auth.currentUser?.uid.trim();
    if (uid == null || uid.isEmpty || _selectedChildId == null) {
      _lastDrawings = [];
      _emitSuccess(isDrawingsLoading: false);
      return;
    }

    // ✅ أول ما نبدأ تحميل الرسومات
    _emitSuccess(isDrawingsLoading: true);

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('children')
          .doc(_selectedChildId)
          .collection('drawings')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .get();

      _lastDrawings = snapshot.docs
          .map((doc) => AllDrawingsModel.fromDoc(doc.id, doc.data()))
          .toList();

      // ✅ خلّصنا تحميل
      _emitSuccess(isDrawingsLoading: false);
    } catch (e) {
      debugPrint('Error loading last drawings: $e');
      // حتى لو صار خطأ، اعتبر التحميل انتهى
      _emitSuccess(isDrawingsLoading: false);
    }
  }

  @override
  Future<void> close() async {
    await _authSub?.cancel();
    await _cancelUserListeners();
    return super.close();
  }
}
