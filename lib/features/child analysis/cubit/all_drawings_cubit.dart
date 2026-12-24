import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:moftahak/features/child%20analysis/model/all_drawings_model.dart';

part 'all_drawings_state.dart';

class AllDrawingsCubit extends Cubit<AllDrawingsState> {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AllDrawingsCubit(this._firestore, this._auth) : super(AllDrawingsInitial());

  Future<void> loadChildDrawings(String childId) async {
    final user = _auth.currentUser;
    final userId = user?.uid.trim();
    if (user == null || userId == null || userId.isEmpty) {
      emit(AllDrawingsError('المستخدم غير مسجل دخول'));
      return;
    }
    if (childId.trim().isEmpty) {
      emit(AllDrawingsError('بيانات الطفل غير موجودة'));
      return;
    }

    emit(AllDrawingsLoading());

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('children')
          .doc(childId)
          .collection('drawings')
          .orderBy('createdAt', descending: true)
          .get();

      final drawings = snapshot.docs
          .map((doc) => AllDrawingsModel.fromDoc(doc.id, doc.data()))
          .toList();

      emit(AllDrawingsLoaded(drawings));
    } on FirebaseException catch (e) {
      debugPrint('AllDrawings Firestore error (${e.code}): $e');
      emit(
        AllDrawingsError(
          e.code == 'permission-denied'
              ? 'لا تملك صلاحية الوصول إلى الرسومات. تحقق من قواعد Firestore'
              : 'فشل في تحميل الرسومات',
        ),
      );
    } catch (e) {
      debugPrint('AllDrawings error: $e');
      emit(AllDrawingsError('فشل في تحميل الرسومات'));
    }
  }
}
