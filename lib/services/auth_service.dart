import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  static final FirebaseAuth _auth =
      FirebaseAuth.instance;

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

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
    required String preferredLocation,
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

        'phone': '',

        'preferredLocation':
        preferredLocation.trim(),

        'emergencyName': '',

        'emergencyPhone': '',

        'isVolunteer': false,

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

  static Future<void> logout() async {
    await _auth.signOut();
  }



  static Stream<
      DocumentSnapshot<Map<String, dynamic>>>
  getUserProfile() {
    String uid =
    getCurrentUserId();

    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots();
  }



  static Future<void> updateProfile({
    required String username,
    required String phone,
    required String preferredLocation,
    required String emergencyName,
    required String emergencyPhone,
  }) async {
    String uid =
    getCurrentUserId();

    await _firestore
        .collection('users')
        .doc(uid)
        .update({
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
    });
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

    DocumentReference<Map<String, dynamic>>
    volunteerRef =
    _firestore
        .collection('volunteers')
        .doc(uid);

    DocumentReference<Map<String, dynamic>>
    userRef =
    _firestore
        .collection('users')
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
        .collection('volunteers')
        .doc(uid)
        .get();

    return document.exists;
  }



  static Stream<
      DocumentSnapshot<Map<String, dynamic>>>
  getVolunteerStatus() {
    String uid =
    getCurrentUserId();

    return _firestore
        .collection('volunteers')
        .doc(uid)
        .snapshots();
  }


  static Stream<
      QuerySnapshot<Map<String, dynamic>>>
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
    required DateTime date,
    required String time,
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

    if (location.trim().isEmpty) {
      throw Exception(
        'Activity location is required.',
      );
    }

    if (time.trim().isEmpty) {
      throw Exception(
        'Activity time is required.',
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

    await _firestore
        .collection(
      'volunteer_activities',
    )
        .add({
      'title':
      title.trim(),

      'location':
      location.trim(),

      'date':
      Timestamp.fromDate(
        date,
      ),

      'time':
      time.trim(),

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
    required DateTime date,
    required String time,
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

    if (location.trim().isEmpty) {
      throw Exception(
        'Activity location is required.',
      );
    }

    if (time.trim().isEmpty) {
      throw Exception(
        'Activity time is required.',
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

    if (activity['creatorId'] != uid) {
      throw Exception(
        'You can only edit activities created by you.',
      );
    }

    await activityRef.update({
      'title':
      title.trim(),

      'location':
      location.trim(),

      'date':
      Timestamp.fromDate(
        date,
      ),

      'time':
      time.trim(),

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

    if (activity['creatorId'] != uid) {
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
      QuerySnapshot<Map<String, dynamic>>>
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