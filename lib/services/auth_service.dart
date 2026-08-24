import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final GoogleSignIn _googleSignIn =
      GoogleSignIn.instance;

  static bool _googleInitialized = false;

  // ==========================================
  // CURRENT USER
  // ==========================================

  static User? get currentUser => _auth.currentUser;

  // ==========================================
  // AUTH STATE
  // ==========================================

  static Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  // ==========================================
  // SIGN UP WITH EMAIL
  // ==========================================

  static Future<String?> signUp({
    required String username,
    required String email,
    required String password,
    required String myKadPassport,
    required String preferredLocation,
  }) async {
    try {
      UserCredential credential =
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      String uid = credential.user!.uid;

      await _firestore.collection('users').doc(uid).set({
        'username': username.trim(),
        'email': email.trim(),
        'myKadPassport': myKadPassport.trim(),
        'phone': '',
        'preferredLocation': preferredLocation.trim(),
        'emergencyName': '',
        'emergencyPhone': '',
        'isVolunteer': false,

        // Used to identify login method
        'loginProvider': 'email',

        'createdAt': FieldValue.serverTimestamp(),
      });

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return 'This email is already registered.';
      }

      if (e.code == 'weak-password') {
        return 'Password must contain at least 6 characters.';
      }

      if (e.code == 'invalid-email') {
        return 'Invalid email address.';
      }

      if (e.code == 'operation-not-allowed') {
        return 'Email login has not been enabled in Firebase.';
      }

      return e.message ?? 'Sign up failed.';
    } catch (e) {
      return 'Sign up error: $e';
    }
  }

  // ==========================================
  // LOGIN WITH EMAIL
  // ==========================================

  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' ||
          e.code == 'wrong-password' ||
          e.code == 'user-not-found') {
        return 'Incorrect email or password.';
      }

      if (e.code == 'invalid-email') {
        return 'Invalid email address.';
      }

      if (e.code == 'too-many-requests') {
        return 'Too many login attempts. Please try again later.';
      }

      if (e.code == 'operation-not-allowed') {
        return 'Email login has not been enabled in Firebase.';
      }

      return e.message ?? 'Login failed.';
    } catch (e) {
      return 'Login error: $e';
    }
  }

  // ==========================================
  // GOOGLE INITIALIZATION
  // ==========================================

  static Future<void> _initializeGoogleSignIn() async {
    if (_googleInitialized) {
      return;
    }

    await _googleSignIn.initialize(
      serverClientId:
      '3hQ4Ww1kawWpNtH5SbSOdgBKyej2',
    );


    _googleInitialized = true;
  }

  // ==========================================
  // LOGIN WITH GOOGLE
  // ==========================================

  static Future<String?> signInWithGoogle() async {
    try {
      await _initializeGoogleSignIn();

      // Open Google account selection
      final GoogleSignInAccount googleUser =
      await _googleSignIn.authenticate();

      // Get Google authentication information
      final GoogleSignInAuthentication googleAuth =
          googleUser.authentication;

      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        return 'Unable to obtain Google ID token.';
      }

      // Convert Google token into Firebase credential
      final OAuthCredential credential =
      GoogleAuthProvider.credential(
        idToken: idToken,
      );

      // Sign in to Firebase Authentication
      final UserCredential userCredential =
      await _auth.signInWithCredential(
        credential,
      );

      final User? firebaseUser =
          userCredential.user;

      if (firebaseUser == null) {
        return 'Google Sign-In failed.';
      }

      String uid = firebaseUser.uid;

      // ==========================================
      // CHECK FIRESTORE PROFILE
      // ==========================================

      DocumentReference<Map<String, dynamic>>
      userReference =
      _firestore.collection('users').doc(uid);

      DocumentSnapshot<Map<String, dynamic>>
      userSnapshot =
      await userReference.get();

      // ==========================================
      // FIRST GOOGLE LOGIN
      // ==========================================

      if (!userSnapshot.exists) {
        await userReference.set({
          'username':
          firebaseUser.displayName ??
              googleUser.displayName ??
              'Google User',

          'email':
          firebaseUser.email ??
              googleUser.email,

          'myKadPassport': '',

          'phone':
          firebaseUser.phoneNumber ?? '',

          'preferredLocation': '',

          'emergencyName': '',

          'emergencyPhone': '',

          'isVolunteer': false,

          'loginProvider': 'google',

          'photoUrl':
          firebaseUser.photoURL ??
              googleUser.photoUrl ??
              '',

          'createdAt':
          FieldValue.serverTimestamp(),
        });
      } else {
        // Existing Google user
        await userReference.update({
          'lastLoginAt':
          FieldValue.serverTimestamp(),
        });
      }

      return null;
    } on GoogleSignInException catch (e) {
      if (e.code ==
          GoogleSignInExceptionCode.canceled) {
        return 'Google Sign-In was cancelled.';
      }

      return e.description ??
          'Google Sign-In failed.';
    } on FirebaseAuthException catch (e) {
      if (e.code ==
          'account-exists-with-different-credential') {
        return 'An account already exists with this email using another login method.';
      }

      if (e.code == 'invalid-credential') {
        return 'Invalid Google credential.';
      }

      if (e.code == 'operation-not-allowed') {
        return 'Google Sign-In has not been enabled in Firebase.';
      }

      return e.message ??
          'Firebase Google Sign-In failed.';
    } catch (e) {
      return 'Google Sign-In error: $e';
    }
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  static Future<void> logout() async {
    try {
      await _auth.signOut();

      if (_googleInitialized) {
        await _googleSignIn.signOut();
      }
    } catch (e) {
      // Firebase logout should still be attempted
      // even if Google logout has an issue.
      await _auth.signOut();
    }
  }

  // ==========================================
  // GET USER PROFILE
  // ==========================================

  static Stream<DocumentSnapshot<Map<String, dynamic>>>
  getUserProfile() {
    String uid = _auth.currentUser!.uid;

    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots();
  }

  // ==========================================
  // UPDATE PROFILE
  // ==========================================

  static Future<void> updateProfile({
    required String username,
    required String phone,
    required String preferredLocation,
    required String emergencyName,
    required String emergencyPhone,
  }) async {
    String uid = _auth.currentUser!.uid;

    await _firestore.collection('users').doc(uid).update({
      'username': username.trim(),
      'phone': phone.trim(),
      'preferredLocation':
      preferredLocation.trim(),
      'emergencyName':
      emergencyName.trim(),
      'emergencyPhone':
      emergencyPhone.trim(),
      'updatedAt':
      FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // VOLUNTEER REGISTRATION
  // ==========================================

  static Future<void> registerVolunteer({
    required String fullName,
    required String myKadPassport,
    required String phone,
    required String address,
    required String emergencyName,
    required String emergencyPhone,
  }) async {
    String uid = _auth.currentUser!.uid;

    await _firestore
        .collection('volunteers')
        .doc(uid)
        .set({
      'userId': uid,
      'fullName': fullName.trim(),
      'myKadPassport':
      myKadPassport.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'emergencyName':
      emergencyName.trim(),
      'emergencyPhone':
      emergencyPhone.trim(),
      'registeredAt':
      FieldValue.serverTimestamp(),
    });

    await _firestore
        .collection('users')
        .doc(uid)
        .update({
      'isVolunteer': true,
    });
  }

  // ==========================================
  // VOLUNTEER ACTIVITIES
  // ==========================================

  static Stream<
      QuerySnapshot<Map<String, dynamic>>>
  getActivities() {
    return _firestore
        .collection('volunteer_activities')
        .snapshots();
  }

  // ==========================================
  // ADD DEMO ACTIVITIES
  // ==========================================

  static Future<void>
  addDemoActivities() async {
    final activities = [
      {
        'title':
        'Food Distribution',

        'location':
        'Kuala Lumpur',

        'date':
        Timestamp.fromDate(
          DateTime(2026, 8, 30),
        ),

        'time':
        '10:00 AM - 6:00 PM',

        'description':
        'Help distribute food and drinking water to flood victims.',

        'availableSlots': 20,
      },
      {
        'title':
        'Cleanup and Recovery',

        'location':
        'Gombak',

        'date':
        Timestamp.fromDate(
          DateTime(2026, 8, 31),
        ),

        'time':
        '8:00 AM - 6:00 PM',

        'description':
        'Help residents clean houses and public areas after floods.',

        'availableSlots': 15,
      },
      {
        'title':
        'Medical Assistance',

        'location':
        'Petaling',

        'date':
        Timestamp.fromDate(
          DateTime(2026, 9, 1),
        ),

        'time':
        '11:00 AM - 7:00 PM',

        'description':
        'Assist the medical team and organise medical supplies.',

        'availableSlots': 10,
      },
      {
        'title':
        'Donation Sorting',

        'location':
        'Klang',

        'date':
        Timestamp.fromDate(
          DateTime(2026, 9, 2),
        ),

        'time':
        '10:00 AM - 6:00 PM',

        'description':
        'Sort donated items and prepare supplies for flood victims.',

        'availableSlots': 25,
      },
    ];

    WriteBatch batch =
    _firestore.batch();

    for (int i = 0;
    i < activities.length;
    i++) {
      DocumentReference<
          Map<String, dynamic>>
      reference =
      _firestore
          .collection(
          'volunteer_activities')
          .doc(
          'activity_${i + 1}');

      batch.set(
        reference,
        activities[i],
      );
    }

    await batch.commit();
  }

  // ==========================================
  // APPLY ACTIVITY
  // ==========================================

  static Future<String?>
  applyActivity({
    required String activityId,
  }) async {
    String uid =
        _auth.currentUser!.uid;

    DocumentReference<
        Map<String, dynamic>>
    activityRef =
    _firestore
        .collection(
        'volunteer_activities')
        .doc(activityId);

    String applicationId =
        '${uid}_$activityId';

    DocumentReference<
        Map<String, dynamic>>
    applicationRef =
    _firestore
        .collection(
        'applications')
        .doc(applicationId);

    try {
      await _firestore.runTransaction(
            (transaction) async {
          DocumentSnapshot<
              Map<String, dynamic>>
          activitySnapshot =
          await transaction.get(
            activityRef,
          );

          DocumentSnapshot<
              Map<String, dynamic>>
          applicationSnapshot =
          await transaction.get(
            applicationRef,
          );

          // Already applied
          if (applicationSnapshot.exists) {
            throw Exception(
              'You already applied for this activity.',
            );
          }

          // Activity not found
          if (!activitySnapshot.exists) {
            throw Exception(
              'Activity not found.',
            );
          }

          Map<String, dynamic> activity =
          activitySnapshot.data()!;

          int slots =
              activity['availableSlots'] ??
                  0;

          if (slots <= 0) {
            throw Exception(
              'No available slots.',
            );
          }

          // Reduce available slot
          transaction.update(
            activityRef,
            {
              'availableSlots':
              slots - 1,
            },
          );

          // Add application record
          transaction.set(
            applicationRef,
            {
              'userId': uid,

              'activityId':
              activityId,

              'activityTitle':
              activity['title'],

              'activityLocation':
              activity['location'],

              'activityDate':
              activity['date'],

              'status':
              'Pending',

              'appliedAt':
              FieldValue
                  .serverTimestamp(),
            },
          );
        },
      );

      return null;
    } catch (e) {
      return e
          .toString()
          .replaceFirst(
        'Exception: ',
        '',
      );
    }
  }

  // ==========================================
  // APPLICATION HISTORY
  // ==========================================

  static Stream<
      QuerySnapshot<Map<String, dynamic>>>
  getApplicationHistory() {
    String uid =
        _auth.currentUser!.uid;

    return _firestore
        .collection('applications')
        .where(
      'userId',
      isEqualTo: uid,
    )
        .snapshots();
  }
}