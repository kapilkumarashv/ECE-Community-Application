import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign up
  Future<UserCredential> signUpWithEmailPassword(
      String email, String password) async {
    try {
      // Create user
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Store user data in Firestore
      await _firestore.collection('Users').doc(userCredential.user!.uid).set({
        'email': email,
        // 'username' can be added in RegisterPage separately
      });

      return userCredential;
    } on FirebaseAuthException catch (e) {
      // Handle Firebase errors
      switch (e.code) {
        case 'email-already-in-use':
          throw Exception('The account already exists for that email.');
        case 'weak-password':
          throw Exception('The password provided is too weak.');
        default:
          throw Exception('Failed to sign up: ${e.message}');
      }
    } catch (e) {
      throw Exception('An error occurred: ${e.toString()}');
    }
  }

  // Sign in
  Future<Map<String, dynamic>> signInWithEmailPassword(
      String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      DocumentSnapshot userDoc = await _firestore
          .collection("Users")
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception("User data not found");
      }

      return userDoc.data() as Map<String, dynamic>;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          throw Exception('No user found for that email.');
        case 'wrong-password':
          throw Exception('Wrong password provided for that user.');
        default:
          throw Exception('Failed to sign in: ${e.message}');
      }
    } catch (e) {
      throw Exception('An error occurred: ${e.toString()}');
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get current user
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Fetch user data from Firestore (username included)
  Future<String?> getUsername() async {
    User? currentUser = _auth.currentUser;
    if (currentUser != null) {
      DocumentSnapshot userSnapshot =
          await _firestore.collection('Users').doc(currentUser.uid).get();
      if (userSnapshot.exists) {
        return userSnapshot.get('username') as String?;
      }
    }
    return null;
  }
}
