// lib/services/rating_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/rating_model.dart';

class RatingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Submit a new rating ───────────────────────────────────────────────────
  Future<void> submitRating(RatingModel rating) async {
    // Save the rating doc
    await _firestore.collection('ratings').add(rating.toMap());

    // Recompute seller's avg + count and store on the seller's user doc
    await _updateSellerStats(rating.sellerId);
  }

  // ── Check if buyer already rated this listing ─────────────────────────────
  Future<bool> hasRated({
    required String buyerId,
    required String listingId,
  }) async {
    final snap = await _firestore
        .collection('ratings')
        .where('buyerId', isEqualTo: buyerId)
        .where('listingId', isEqualTo: listingId)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  // ── All ratings for a seller (real-time) ──────────────────────────────────
  Stream<List<RatingModel>> sellerRatings(String sellerId) {
    return _firestore
        .collection('ratings')
        .where('sellerId', isEqualTo: sellerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => RatingModel.fromMap(d.data(), d.id))
        .toList());
  }

  // ── Seller summary (avg + count) ──────────────────────────────────────────
  Future<Map<String, dynamic>> getSellerStats(String sellerId) async {
    final snap = await _firestore
        .collection('ratings')
        .where('sellerId', isEqualTo: sellerId)
        .get();

    if (snap.docs.isEmpty) return {'avg': 0.0, 'count': 0};

    final ratings = snap.docs
        .map((d) => RatingModel.fromMap(d.data(), d.id))
        .toList();
    final avg = ratings.map((r) => r.stars).reduce((a, b) => a + b) /
        ratings.length;
    return {'avg': avg, 'count': ratings.length};
  }

  // ── Recompute and store stats on the user doc ─────────────────────────────
  Future<void> _updateSellerStats(String sellerId) async {
    final stats = await getSellerStats(sellerId);
    await _firestore.collection('users').doc(sellerId).update({
      'ratingAvg': stats['avg'],
      'ratingCount': stats['count'],
    });
  }
}