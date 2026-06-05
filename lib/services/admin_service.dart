// lib/services/admin_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/listing_model.dart';
import '../models/user_model.dart';

class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get all users (for admin)
  Stream<List<UserModel>> getAllUsers() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  // Get all listings (for admin)
  Stream<List<ListingModel>> getAllListings() {
    return _firestore
        .collection('listings')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => ListingModel.fromMap(doc.data(), doc.id))
        .toList());
  }

  // Admin delete any listing (bypass ownership)
  Future<void> adminDeleteListing(String listingId) async {
    await _firestore.collection('listings').doc(listingId).delete();
  }

  // Get marketplace stats
  Future<Map<String, dynamic>> getStats() async {
    final usersSnapshot = await _firestore.collection('users').get();
    final listingsSnapshot = await _firestore.collection('listings').get();
    final ratingsSnapshot = await _firestore.collection('ratings').get();

    return {
      'totalUsers': usersSnapshot.size,
      'totalListings': listingsSnapshot.size,
      'totalRatings': ratingsSnapshot.size,
    };
  }
}