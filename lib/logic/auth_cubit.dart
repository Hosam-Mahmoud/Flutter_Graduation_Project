import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/user_model.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthInitial());

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> updateUserStatus(bool isOnline) async {
    if (_auth.currentUser != null) {
      try {
        await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
          'isOnline': isOnline,
          'lastSeen': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (e) {
        print('Error updating user status: $e');
      }
    }
  }

  Future<void> loginUser({required String email, required String password}) async {
    emit(AuthLoading());
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      
      await updateUserStatus(true);
      
      emit(AuthSuccess());
    } on FirebaseAuthException catch (e) {
      emit(AuthFailure(e.message ?? 'Login failed'));
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> registerUser({
    required String name,
    required String email,
    required String password,
  }) async {
    emit(AuthLoading());
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      UserModel userModel = UserModel(
        uId: userCredential.user!.uid,
        email: email,
        name: name,
        isOnline: true,
        lastSeen: DateTime.now().toUtc().toIso8601String(),
      );
      
      await _firestore.collection('users').doc(userModel.uId).set(userModel.toMap());
      
      emit(AuthSuccess());
    } on FirebaseAuthException catch (e) {
      String errorMsg = e.message ?? 'Registration failed';
      if (e.code == 'email-already-in-use') {
        errorMsg = 'Email already in use';
      }
      emit(AuthFailure(errorMsg));
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }
}