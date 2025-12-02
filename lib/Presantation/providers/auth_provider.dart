// auth_provider.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum AuthStatus { initial, loading, success, failure }

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.initial;
  String _errorText = "";

  AuthStatus get status => _status;

  String get errorText => _errorText;

  Future<bool> loginUser(String email, String password) async {
    _status = AuthStatus.loading;
    _errorText = "";
    notifyListeners();

    try {
      final authResult = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = authResult.user;

      if (user != null) {
        final usersSnapshot = await FirebaseFirestore.instance.collection(
            'users').doc(user.uid).get();

        if (usersSnapshot.exists) {
          final data = usersSnapshot.data() as Map<String, dynamic>;
          final role = data['role'];

          if (role == 'user') {
            _status = AuthStatus.success;
            notifyListeners();
            return true; // Login successful and role validated
          }
        }

        // Handle invalid role/user not found in Firestore
        await FirebaseAuth.instance
            .signOut(); // Force sign out the authenticated user
        _errorText = "Invalid role or user data missing.";
        _status = AuthStatus.failure;
        notifyListeners();
        return false;
      }
    } on FirebaseAuthException {
      _errorText =
      "Invalid Login Details. Please check your email and password.";
      _status = AuthStatus.failure;
      notifyListeners();
    } catch (e) {
      _errorText = "An unexpected error occurred.";
      _status = AuthStatus.failure;
      notifyListeners();
    }
    return false;
  }

  void resetStatus() {

    if (_status == AuthStatus.success) {
      _status = AuthStatus.initial;
      _errorText = ""; // Clear any residual error text as well
      notifyListeners();
    }
  }
}