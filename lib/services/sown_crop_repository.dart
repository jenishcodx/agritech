import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/sown_crop_model.dart';

class SownCropRepository {
  SownCropRepository._internal() {
    cropsNotifier = ValueNotifier<List<SownCropModel>>(
      List.from(SownCropModel.initialSampleCrops),
    );
  }

  static final SownCropRepository instance = SownCropRepository._internal();

  late final ValueNotifier<List<SownCropModel>> cropsNotifier;

  List<SownCropModel> get crops => cropsNotifier.value;

  /// Loads sown crops for authenticated user from Cloud Firestore users/{uid}/sown_crops.
  Future<void> loadCropsForCurrentUser([String? targetUid]) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final user = FirebaseAuth.instance.currentUser;
      final uid = targetUid ?? user?.uid;
      if (uid == null || uid.isEmpty) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('sown_crops')
          .get();

      if (snapshot.docs.isNotEmpty) {
        final loadedCrops = snapshot.docs.map((doc) {
          return SownCropModel.fromFirestore(doc.id, doc.data());
        }).toList();
        cropsNotifier.value = loadedCrops;
      } else {
        // Seed default initial sample crops into Firestore for newly registered farmer
        final initial = SownCropModel.initialSampleCrops;
        cropsNotifier.value = List.from(initial);
        final batch = FirebaseFirestore.instance.batch();
        for (final crop in initial) {
          final docRef = FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('sown_crops')
              .doc(crop.id);
          batch.set(docRef, crop.toFirestore());
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('Error loading sown crops from Firestore: $e');
    }
  }

  void addCrop(SownCropModel crop) {
    final updatedList = [crop, ...cropsNotifier.value];
    cropsNotifier.value = updatedList;

    _syncAddCropToFirestore(crop);
  }

  Future<void> _syncAddCropToFirestore(SownCropModel crop) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('sown_crops')
          .doc(crop.id)
          .set(crop.toFirestore());
    } catch (e) {
      debugPrint('Error syncing added crop to Firestore: $e');
    }
  }

  void removeCrop(String id) {
    final updatedList =
        cropsNotifier.value.where((crop) => crop.id != id).toList();
    cropsNotifier.value = updatedList;

    _syncDeleteCropFromFirestore(id);
  }

  Future<void> _syncDeleteCropFromFirestore(String id) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('sown_crops')
          .doc(id)
          .delete();
    } catch (e) {
      debugPrint('Error syncing deleted crop from Firestore: $e');
    }
  }

  void updateCrop(SownCropModel updatedCrop) {
    final updatedList = cropsNotifier.value.map((crop) {
      return crop.id == updatedCrop.id ? updatedCrop : crop;
    }).toList();
    cropsNotifier.value = updatedList;

    _syncAddCropToFirestore(updatedCrop);
  }

  void resetToDefault() {
    cropsNotifier.value = List.from(SownCropModel.initialSampleCrops);
  }

  int get totalActiveCropsCount {
    return cropsNotifier.value
        .where((c) => c.growthStage != 'Harvested')
        .length;
  }

  String get totalAreaSummary {
    double totalAcres = 0;
    double totalBigha = 0;

    for (final crop in cropsNotifier.value) {
      if (crop.areaUnit.toLowerCase().contains('acre')) {
        totalAcres += crop.landArea;
      } else if (crop.areaUnit.toLowerCase().contains('bigha')) {
        totalBigha += crop.landArea;
      } else {
        totalAcres += crop.landArea;
      }
    }

    final parts = <String>[];
    if (totalAcres > 0) {
      parts.add(
          '${totalAcres.toStringAsFixed(totalAcres.truncateToDouble() == totalAcres ? 0 : 1)} Acres');
    }
    if (totalBigha > 0) {
      parts.add(
          '${totalBigha.toStringAsFixed(totalBigha.truncateToDouble() == totalBigha ? 0 : 1)} Bigha');
    }

    return parts.isEmpty ? '0 Acres' : parts.join(' + ');
  }
}
