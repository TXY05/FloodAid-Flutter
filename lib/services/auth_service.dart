import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth =
      FirebaseAuth.instance;

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final GoogleSignIn _googleSignIn =
      GoogleSignIn.instance;

  static Future<void>? _googleInitialization;

  static User? get currentUser =>
      _auth.currentUser;

  static String getCurrentUserId() {
    User? user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'User is not logged in.',
      );
    }

    return user.uid;
  }

  static Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  static Future<String?> signUp({
    required String username,
    required String email,
    required String password,
    required String myKadPassport,
    required String phone,
    required String preferredLocation,
    required String preferredStateCode,
    required String preferredDistrict,
  }) async {
    try {
      UserCredential credential =
      await _auth
          .createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      String uid =
          credential.user!.uid;

      await _firestore
          .collection('users')
          .doc(uid)
          .set({
        'username':
        username.trim(),

        'email':
        email.trim(),

        'myKadPassport':
        myKadPassport.trim(),

        'phone':
        phone.trim(),

        'preferredLocation':
        preferredLocation.trim(),

        'preferredStateCode':
        preferredStateCode.trim(),

        'preferredDistrict':
        preferredDistrict.trim(),

        'emergencyName': '',

        'emergencyPhone': '',

        'isVolunteer': false,

        'loginProvider':
        'email',

        'createdAt':
        FieldValue.serverTimestamp(),
      });

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code ==
          'email-already-in-use') {
        return 'This email is already registered.';
      }

      if (e.code ==
          'weak-password') {
        return 'Password must contain at least 6 characters.';
      }

      if (e.code ==
          'invalid-email') {
        return 'Invalid email address.';
      }

      if (e.code ==
          'operation-not-allowed') {
        return 'Email login has not been enabled in Firebase.';
      }

      return e.message ??
          'Sign up failed.';
    } catch (e) {
      return 'Sign up error: $e';
    }
  }

  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth
          .signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code ==
          'invalid-credential' ||
          e.code ==
              'wrong-password' ||
          e.code ==
              'user-not-found') {
        return 'Incorrect email or password.';
      }

      if (e.code ==
          'invalid-email') {
        return 'Invalid email address.';
      }

      if (e.code ==
          'too-many-requests') {
        return 'Too many login attempts. Please try again later.';
      }

      if (e.code ==
          'operation-not-allowed') {
        return 'Email login has not been enabled in Firebase.';
      }

      return e.message ??
          'Login failed.';
    } catch (e) {
      return 'Login error: $e';
    }
  }

  static Future<void>
  _initializeGoogleSignIn() async {
    if (_googleInitialization == null) {
      _googleInitialization =
          _googleSignIn.initialize();
    }

    await _googleInitialization!;
  }

  static Future<String?>
  signInWithGoogle() async {
    try {
      await _initializeGoogleSignIn();

      GoogleSignInAccount googleUser =
      await _googleSignIn
          .authenticate();

      GoogleSignInAuthentication
      googleAuth =
          googleUser.authentication;

      String? idToken =
          googleAuth.idToken;

      if (idToken == null) {
        return 'Unable to get Google login information.';
      }

      OAuthCredential credential =
      GoogleAuthProvider.credential(
        idToken: idToken,
      );

      UserCredential userCredential =
      await _auth
          .signInWithCredential(
        credential,
      );

      User? firebaseUser =
          userCredential.user;

      if (firebaseUser == null) {
        return 'Google Sign-In failed.';
      }

      String uid =
          firebaseUser.uid;

      DocumentReference<
          Map<String, dynamic>>
      userRef =
      _firestore
          .collection('users')
          .doc(uid);

      DocumentSnapshot<
          Map<String, dynamic>>
      userSnapshot =
      await userRef.get();

      if (!userSnapshot.exists) {
        await userRef.set({
          'username':
          firebaseUser.displayName ??
              googleUser.displayName ??
              'Google User',

          'email':
          firebaseUser.email ??
              googleUser.email,

          'myKadPassport': '',

          'phone':
          firebaseUser.phoneNumber ??
              '',

          'preferredLocation': '',

          'preferredStateCode': '',

          'preferredDistrict': '',

          'emergencyName': '',

          'emergencyPhone': '',

          'isVolunteer': false,

          'loginProvider':
          'google',

          'photoUrl':
          firebaseUser.photoURL ??
              googleUser.photoUrl ??
              '',

          'createdAt':
          FieldValue
              .serverTimestamp(),

          'lastLoginAt':
          FieldValue
              .serverTimestamp(),
        });
      } else {
        await userRef.set(
          {
            'email':
            firebaseUser.email ??
                googleUser.email,

            'loginProvider':
            'google',

            'photoUrl':
            firebaseUser.photoURL ??
                googleUser.photoUrl ??
                '',

            'lastLoginAt':
            FieldValue
                .serverTimestamp(),
          },
          SetOptions(
            merge: true,
          ),
        );
      }

      return null;
    } on GoogleSignInException catch (e) {
      if (e.code ==
          GoogleSignInExceptionCode
              .canceled) {
        return 'Google Sign-In was cancelled.';
      }

      return e.description ??
          'Google Sign-In failed.';
    } on FirebaseAuthException catch (e) {
      if (e.code ==
          'account-exists-with-different-credential') {
        return 'An account already exists with this email using another login method.';
      }

      if (e.code ==
          'invalid-credential') {
        return 'Invalid Google login credential.';
      }

      if (e.code ==
          'operation-not-allowed') {
        return 'Google Sign-In has not been enabled in Firebase.';
      }

      if (e.code ==
          'user-disabled') {
        return 'This account has been disabled.';
      }

      return e.message ??
          'Firebase Google Sign-In failed.';
    } catch (e) {
      return 'Google Sign-In error: $e';
    }
  }

  static Future<void> logout() async {
    try {
      await _initializeGoogleSignIn();

      await _googleSignIn
          .signOut();
    } catch (_) {}

    await _auth.signOut();
  }

  static Stream<
      DocumentSnapshot<
          Map<String, dynamic>>>
  getUserProfile() {
    String uid =
    getCurrentUserId();

    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots();
  }

  static Future<Map<String, dynamic>?>
  getCurrentUserData() async {
    String uid =
    getCurrentUserId();

    DocumentSnapshot<
        Map<String, dynamic>>
    document =
    await _firestore
        .collection('users')
        .doc(uid)
        .get();

    if (!document.exists) {
      return null;
    }

    return document.data();
  }

  static Future<void> updateProfile({
    required String username,
    required String phone,
    required String preferredLocation,
    String? preferredStateCode,
    String? preferredDistrict,
    required String emergencyName,
    required String emergencyPhone,
  }) async {
    String uid =
    getCurrentUserId();

    Map<String, dynamic> updates = {
      'username':
      username.trim(),

      'phone':
      phone.trim(),

      'preferredLocation':
      preferredLocation.trim(),

      'emergencyName':
      emergencyName.trim(),

      'emergencyPhone':
      emergencyPhone.trim(),

      'updatedAt':
      FieldValue.serverTimestamp(),
    };

    if (preferredStateCode != null) {
      updates['preferredStateCode'] =
          preferredStateCode.trim();
    }

    if (preferredDistrict != null) {
      updates['preferredDistrict'] =
          preferredDistrict.trim();
    }

    await _firestore
        .collection('users')
        .doc(uid)
        .update(
      updates,
    );
  }

  static Future<void> registerVolunteer({
    required String fullName,
    required String myKadPassport,
    required String phone,
    required String address,
    required String emergencyName,
    required String emergencyPhone,
  }) async {
    String uid =
    getCurrentUserId();

    DocumentReference<
        Map<String, dynamic>>
    volunteerRef =
    _firestore
        .collection(
      'volunteers',
    )
        .doc(uid);

    DocumentReference<
        Map<String, dynamic>>
    userRef =
    _firestore
        .collection(
      'users',
    )
        .doc(uid);

    await _firestore.runTransaction(
          (transaction) async {
        DocumentSnapshot<
            Map<String, dynamic>>
        volunteerSnapshot =
        await transaction.get(
          volunteerRef,
        );

        if (volunteerSnapshot.exists) {
          throw Exception(
            'You are already registered as a volunteer.',
          );
        }

        transaction.set(
          volunteerRef,
          {
            'userId':
            uid,

            'fullName':
            fullName.trim(),

            'myKadPassport':
            myKadPassport.trim(),

            'phone':
            phone.trim(),

            'address':
            address.trim(),

            'emergencyName':
            emergencyName.trim(),

            'emergencyPhone':
            emergencyPhone.trim(),

            'registeredAt':
            FieldValue
                .serverTimestamp(),
          },
        );

        transaction.update(
          userRef,
          {
            'isVolunteer':
            true,
          },
        );
      },
    );
  }

  static Future<bool>
  isRegisteredVolunteer() async {
    String uid =
    getCurrentUserId();

    DocumentSnapshot<
        Map<String, dynamic>>
    document =
    await _firestore
        .collection(
      'volunteers',
    )
        .doc(uid)
        .get();

    return document.exists;
  }

  static Stream<
      DocumentSnapshot<
          Map<String, dynamic>>>
  getVolunteerStatus() {
    String uid =
    getCurrentUserId();

    return _firestore
        .collection(
      'volunteers',
    )
        .doc(uid)
        .snapshots();
  }

  static Stream<
      QuerySnapshot<
          Map<String, dynamic>>>
  getActivities() {
    return _firestore
        .collection(
      'volunteer_activities',
    )
        .snapshots();
  }

  static Future<void> createActivity({
    required String title,
    required String location,
    required String stateCode,
    required String district,
    required DateTime date,
    required DateTime endDate,
    required String time,
    required String startTime,
    required String endTime,
    required String description,
    required int availableSlots,
  }) async {
    String uid =
    getCurrentUserId();

    bool registered =
    await isRegisteredVolunteer();

    if (!registered) {
      throw Exception(
        'Please register as a volunteer before creating an activity.',
      );
    }

    if (title.trim().isEmpty) {
      throw Exception(
        'Activity title is required.',
      );
    }

    if (!RegExp(
      r'^[A-Za-z ]+$',
    ).hasMatch(
      title.trim(),
    )) {
      throw Exception(
        'Activity title can only contain English letters.',
      );
    }

    if (location.trim().isEmpty) {
      throw Exception(
        'Activity state is required.',
      );
    }

    if (district.trim().isEmpty) {
      throw Exception(
        'Activity district is required.',
      );
    }

    if (endDate.isBefore(date)) {
      throw Exception(
        'To Date cannot be before From Date.',
      );
    }

    if (availableSlots <= 0) {
      throw Exception(
        'Available slots must be greater than 0.',
      );
    }

    if (description.trim().isEmpty) {
      throw Exception(
        'Activity description is required.',
      );
    }

    await _firestore
        .collection(
      'volunteer_activities',
    )
        .add({
      'title':
      title.trim(),

      'location':
      location.trim(),

      'stateCode':
      stateCode.trim(),

      'district':
      district.trim(),

      'date':
      Timestamp.fromDate(
        date,
      ),

      'endDate':
      Timestamp.fromDate(
        endDate,
      ),

      'time':
      time.trim(),

      'startTime':
      startTime.trim(),

      'endTime':
      endTime.trim(),

      'description':
      description.trim(),

      'availableSlots':
      availableSlots,

      'creatorId':
      uid,

      'createdAt':
      FieldValue.serverTimestamp(),
    });
  }

  static bool isActivityCreator(
      Map<String, dynamic> activity,
      ) {
    User? user =
        _auth.currentUser;

    if (user == null) {
      return false;
    }

    return activity['creatorId'] ==
        user.uid;
  }

  static Future<void> updateActivity({
    required String activityId,
    required String title,
    required String location,
    required String stateCode,
    required String district,
    required DateTime date,
    required DateTime endDate,
    required String time,
    required String startTime,
    required String endTime,
    required String description,
    required int availableSlots,
  }) async {
    String uid =
    getCurrentUserId();

    if (title.trim().isEmpty) {
      throw Exception(
        'Activity title is required.',
      );
    }

    if (!RegExp(
      r'^[A-Za-z ]+$',
    ).hasMatch(
      title.trim(),
    )) {
      throw Exception(
        'Activity title can only contain English letters.',
      );
    }

    if (location.trim().isEmpty) {
      throw Exception(
        'Activity state is required.',
      );
    }

    if (district.trim().isEmpty) {
      throw Exception(
        'Activity district is required.',
      );
    }

    if (endDate.isBefore(date)) {
      throw Exception(
        'To Date cannot be before From Date.',
      );
    }

    if (description.trim().isEmpty) {
      throw Exception(
        'Activity description is required.',
      );
    }

    if (availableSlots <= 0) {
      throw Exception(
        'Available slots must be greater than 0.',
      );
    }

    DocumentReference<
        Map<String, dynamic>>
    activityRef =
    _firestore
        .collection(
      'volunteer_activities',
    )
        .doc(
      activityId,
    );

    DocumentSnapshot<
        Map<String, dynamic>>
    snapshot =
    await activityRef.get();

    if (!snapshot.exists) {
      throw Exception(
        'Activity not found.',
      );
    }

    Map<String, dynamic> activity =
    snapshot.data()!;

    if (activity['creatorId'] !=
        uid) {
      throw Exception(
        'You can only edit activities created by you.',
      );
    }

    await activityRef.update({
      'title':
      title.trim(),

      'location':
      location.trim(),

      'stateCode':
      stateCode.trim(),

      'district':
      district.trim(),

      'date':
      Timestamp.fromDate(
        date,
      ),

      'endDate':
      Timestamp.fromDate(
        endDate,
      ),

      'time':
      time.trim(),

      'startTime':
      startTime.trim(),

      'endTime':
      endTime.trim(),

      'description':
      description.trim(),

      'availableSlots':
      availableSlots,

      'updatedAt':
      FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteActivity({
    required String activityId,
  }) async {
    String uid =
    getCurrentUserId();

    DocumentReference<
        Map<String, dynamic>>
    activityRef =
    _firestore
        .collection(
      'volunteer_activities',
    )
        .doc(activityId);

    DocumentSnapshot<
        Map<String, dynamic>>
    snapshot =
    await activityRef.get();

    if (!snapshot.exists) {
      throw Exception(
        'Activity not found.',
      );
    }

    Map<String, dynamic> activity =
    snapshot.data()!;

    if (activity['creatorId'] !=
        uid) {
      throw Exception(
        'You can only delete activities created by you.',
      );
    }

    await activityRef.delete();
  }

  static Future<String?> applyActivity({
    required String activityId,
  }) async {
    String uid =
    getCurrentUserId();

    bool volunteer =
    await isRegisteredVolunteer();

    if (!volunteer) {
      return 'Please register as a volunteer before applying for an activity.';
    }

    DocumentReference<
        Map<String, dynamic>>
    activityRef =
    _firestore
        .collection(
      'volunteer_activities',
    )
        .doc(activityId);

    String applicationId =
        '${uid}_$activityId';

    DocumentReference<
        Map<String, dynamic>>
    applicationRef =
    _firestore
        .collection(
      'applications',
    )
        .doc(
      applicationId,
    );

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

          if (!activitySnapshot.exists) {
            throw Exception(
              'Activity not found.',
            );
          }

          if (applicationSnapshot.exists) {
            throw Exception(
              'You already applied for this activity.',
            );
          }

          Map<String, dynamic> activity =
          activitySnapshot.data()!;

          if (activity['creatorId'] ==
              uid) {
            throw Exception(
              'You cannot apply for an activity created by yourself.',
            );
          }

          int slots =
              activity[
              'availableSlots'] ??
                  0;

          if (slots <= 0) {
            throw Exception(
              'No available slots.',
            );
          }

          transaction.update(
            activityRef,
            {
              'availableSlots':
              slots - 1,
            },
          );

          transaction.set(
            applicationRef,
            {
              'userId':
              uid,

              'activityId':
              activityId,

              'activityTitle':
              activity['title'],

              'activityLocation':
              activity['location'],

              'activityDate':
              activity['date'],

              'status':
              'Applied',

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

  static Stream<
      QuerySnapshot<
          Map<String, dynamic>>>
  getApplicationHistory() {
    String uid =
    getCurrentUserId();

    return _firestore
        .collection(
      'applications',
    )
        .where(
      'userId',
      isEqualTo: uid,
    )
        .snapshots();
  }
}