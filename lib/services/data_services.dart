import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:floodaid_flutter/model/shelter_model.dart';
import 'package:floodaid_flutter/model/status_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FloodDataService {
  static const String _storageKey = 'flood_status_data';
  static const String _shelterStorageKey = 'shelter_data';
  static const String _monitoredStationKey = 'monitored_station';

  static Future<void> saveMonitoredStation({
    required String stationId,
    required String stationName,
    required String stateCode,
    required String districtName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'stationId': stationId,
      'stationName': stationName,
      'stateCode': stateCode,
      'districtName': districtName,
    };
    await prefs.setString(_monitoredStationKey, jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> getMonitoredStation() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_monitoredStationKey);
    if (jsonString == null) {
      return null;
    }
    return Map<String, dynamic>.from(jsonDecode(jsonString));
  }

  static Future<void> clearMonitoredStation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_monitoredStationKey);
  }

  static Future<FloodStatus?> getMonitoredStationStatus() async {
    final monitored = await getMonitoredStation();

    if (monitored == null) {
      return null;
    }

    final stateCode = monitored['stateCode'].toString();

    final districtName = monitored['districtName'].toString();

    final stationId = monitored['stationId'].toString();

    final firestore = FirebaseFirestore.instance;

    final stationDoc = await firestore
        .collection('states')
        .doc(stateCode)
        .collection('districts')
        .doc(districtName)
        .collection('stations')
        .doc(stationId)
        .get();

    if (!stationDoc.exists) {
      return null;
    }

    return FloodStatus.fromFirestore(stationDoc.data()!);
  }

  static Future<void> fetchAndSave() async {
    final firestore = FirebaseFirestore.instance;

    final floodSnapshot = await firestore.collection('states').get();

    final List<FloodStatus> floodData = [];

    final shelterSnapshot = await firestore.collection('shelters').get();

    final List<Shelter> shelterData = [];

    for (final stateDoc in floodSnapshot.docs) {
      final districtsSnapshot = await stateDoc.reference
          .collection('districts')
          .get();

      for (final districtDoc in districtsSnapshot.docs) {
        final stationsSnapshot = await districtDoc.reference
            .collection('stations')
            .get();

        for (final stationDoc in stationsSnapshot.docs) {
          final data = stationDoc.data();

          floodData.add(FloodStatus.fromFirestore(data));
        }
      }
    }

    for (final doc in shelterSnapshot.docs) {
      final data = doc.data();

      shelterData.add(Shelter.fromMap(data));
    }

    final prefs = await SharedPreferences.getInstance();

    final floodJsonData = floodData.map((item) => item.toMap()).toList();

    await prefs.setString(_storageKey, jsonEncode(floodJsonData));

    final shelterJsonData = shelterData.map((item) => item.toMap()).toList();

    await prefs.setString(_shelterStorageKey, jsonEncode(shelterJsonData));
  }

  static Future<List<Map<String, dynamic>>> getMySosRequests({
    int limit = 3,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return [];
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('sos_requests')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) {
      return {'id': doc.id, ...doc.data()};
    }).toList();
  }

  static Future<List<FloodStatus>> getAll() async {
    final firestore = FirebaseFirestore.instance;

    final List<FloodStatus> floodData = [];

    final statesSnapshot = await firestore.collection('states').get();

    for (final stateDoc in statesSnapshot.docs) {
      final districtsSnapshot = await stateDoc.reference
          .collection('districts')
          .get();

      for (final districtDoc in districtsSnapshot.docs) {
        final stationsSnapshot = await districtDoc.reference
            .collection('stations')
            .get();

        for (final stationDoc in stationsSnapshot.docs) {
          final data = stationDoc.data();

          floodData.add(FloodStatus.fromFirestore(data));
        }
      }
    }

    return floodData;
  }

  static Future<FloodStatus?> getStatus(String state) async {
    final data = await getAll();

    try {
      return data.firstWhere((item) => item.state == state);
    } catch (_) {
      return null;
    }
  }

  static Future<List<Shelter>> getAllShelters() async {
    final prefs = await SharedPreferences.getInstance();

    final jsonString = prefs.getString(_shelterStorageKey);

    if (jsonString == null) {
      return [];
    }

    final List<dynamic> decoded = jsonDecode(jsonString);

    return decoded
        .map((item) => Shelter.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> getStates() async {
    final firestore = FirebaseFirestore.instance;

    final snapshot = await firestore.collection('states').get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return {'code': doc.id, 'name': data['stateName']?.toString() ?? doc.id};
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> getDistricts(
    String stateCode,
  ) async {
    final firestore = FirebaseFirestore.instance;

    final snapshot = await firestore
        .collection('states')
        .doc(stateCode)
        .collection('districts')
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return {'name': data['district']?.toString() ?? doc.id};
    }).toList();
  }

  static Future<List<FloodStatus>> getStations(
    String stateCode,
    String districtName,
  ) async {
    final firestore = FirebaseFirestore.instance;

    final snapshot = await firestore
        .collection('states')
        .doc(stateCode)
        .collection('districts')
        .doc(districtName)
        .collection('stations')
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return FloodStatus.fromFirestore({
        ...data,
        'stationId': data['stationId'] ?? doc.id,
      });
    }).toList();
  }

  static Future<List<FloodStatus>> getStationHistory({
    required String stateCode,
    required String districtName,
    required String stationId,
  }) async {
    final firestore = FirebaseFirestore.instance;

    final stationRef = firestore
        .collection('states')
        .doc(stateCode)
        .collection('districts')
        .doc(districtName)
        .collection('stations')
        .doc(stationId);

    try {
      final snapshot = await stationRef
          .collection('history')
          .orderBy('updatedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();

        return FloodStatus(
          stationId: data['stationId']?.toString() ?? stationId,
          state: data['stateName']?.toString() ?? stateCode,
          district: data['district']?.toString() ?? districtName,
          stationName: data['stationName']?.toString() ?? '',
          status: data['status']?.toString() ?? 'unknown',
          updatedAt: data['updatedAt']?.toString() ?? '',
          waterLevel: data['waterLevel'] is num
              ? (data['waterLevel'] as num).toDouble()
              : null,
        );
      }).toList();
    } catch (e) {
      rethrow;
    }
  }
}
