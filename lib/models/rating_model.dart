// lib/models/rating_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class RatingModel {
  final String id;
  final String sellerId;       // who was rated
  final String buyerId;        // who gave the rating
  final String buyerName;
  final String listingId;      // which listing the deal was about
  final String listingTitle;
  final int stars;             // 1-5
  final String comment;
  final DateTime createdAt;

  RatingModel({
    required this.id,
    required this.sellerId,
    required this.buyerId,
    required this.buyerName,
    required this.listingId,
    required this.listingTitle,
    required this.stars,
    required this.comment,
    required this.createdAt,
  });

  factory RatingModel.fromMap(Map<String, dynamic> map, String id) {
    return RatingModel(
      id: id,
      sellerId: map['sellerId'] ?? '',
      buyerId: map['buyerId'] ?? '',
      buyerName: map['buyerName'] ?? '',
      listingId: map['listingId'] ?? '',
      listingTitle: map['listingTitle'] ?? '',
      stars: (map['stars'] as num?)?.toInt() ?? 5,
      comment: map['comment'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sellerId': sellerId,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'listingId': listingId,
      'listingTitle': listingTitle,
      'stars': stars,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}