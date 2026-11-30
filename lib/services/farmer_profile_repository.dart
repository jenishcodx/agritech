import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/farmer_profile_model.dart';

class FarmerProfileRepository {
  FarmerProfileRepository._internal() {
    profileNotifier = ValueNotifier<FarmerProfileModel>(
      FarmerProfileModel.defaultProfile,
    );
  }

  static final FarmerProfileRepository instance =
      FarmerProfileRepository._internal();

  late final ValueNotifier<FarmerProfileModel> profileNotifier;

  FarmerProfileModel get profile => profileNotifier.value;

  /// Loads profile for current authenticated Firebase user from Cloud Firestore.
  Future<void> loadProfileForCurrentUser([String? targetUid]) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final user = FirebaseAuth.instance.currentUser;
      final uid = targetUid ?? user?.uid;
      if (uid == null || uid.isEmpty) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final loaded = FarmerProfileModel.fromFirestore(
          data,
          defaultEmail: user?.email,
        );
        profileNotifier.value = loaded;
      } else if (user != null) {
        // Initialize from Firebase Auth info if doc is empty
        final initial = FarmerProfileModel(
          fullName: user.displayName?.isNotEmpty == true
              ? user.displayName!
              : 'Farmer',
          email: user.email ?? '',
          phoneNumber: user.phoneNumber ?? '',
          village: 'Anand',
          district: 'Gujarat',
          totalLandArea: 5.0,
          landUnit: 'Acres',
          farmingType: 'Organic & Modern Farming',
          primaryCrops: 'Cotton, Wheat',
          kisanId: 'GJ-KISAN-${uid.length >= 6 ? uid.substring(0, 6).toUpperCase() : uid}',
          avatarIndex: 0,
        );
        profileNotifier.value = initial;
        await saveProfile(initial);
      }
    } catch (e) {
      debugPrint('Error loading profile from Firestore: $e');
    }
  }

  /// Updates profile in memory and asynchronously persists to Cloud Firestore.
  Future<bool> saveProfile(FarmerProfileModel updated) async {
    profileNotifier.value = updated;

    try {
      if (Firebase.apps.isEmpty) return true;
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Update display name in Firebase Auth
        if (updated.fullName.isNotEmpty) {
          await user.updateDisplayName(updated.fullName);
        }

        // Save profile to Cloud Firestore users/{uid}
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(
          {
            ...updated.toFirestore(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
      return true;
    } catch (e) {
      debugPrint('Error saving profile to Firestore: $e');
      return false;
    }
  }

  void updateProfile(FarmerProfileModel updated) {
    saveProfile(updated);
  }

  bool verifyPassword(String currentPassword) {
    return profileNotifier.value.password == currentPassword;
  }

  bool changePassword(String currentPassword, String newPassword) {
    if (verifyPassword(currentPassword)) {
      profileNotifier.value = profileNotifier.value.copyWith(
        password: newPassword,
      );
      return true;
    }
    return false;
  }

  void resetToDefault() {
    profileNotifier.value = FarmerProfileModel.defaultProfile;
  }
}
