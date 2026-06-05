// lib/models/chat_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a conversation thread between a buyer and a seller about a listing.
class ChatModel {
  final String id;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String listingId;
  final String listingTitle;
  final String listingImageUrl;
  final String lastMessage;
  final DateTime lastMessageTime;
  final String lastMessageSenderId;
  final int unreadBuyer;   // unread count for buyer
  final int unreadSeller;  // unread count for seller

  ChatModel({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.listingId,
    required this.listingTitle,
    required this.listingImageUrl,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastMessageSenderId,
    this.unreadBuyer = 0,
    this.unreadSeller = 0,
  });

  factory ChatModel.fromMap(Map<String, dynamic> map, String id) {
    return ChatModel(
      id: id,
      buyerId: map['buyerId'] ?? '',
      buyerName: map['buyerName'] ?? '',
      sellerId: map['sellerId'] ?? '',
      sellerName: map['sellerName'] ?? '',
      listingId: map['listingId'] ?? '',
      listingTitle: map['listingTitle'] ?? '',
      listingImageUrl: map['listingImageUrl'] ?? '',
      lastMessage: map['lastMessage'] ?? '',
      lastMessageTime: (map['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastMessageSenderId: map['lastMessageSenderId'] ?? '',
      unreadBuyer: map['unreadBuyer'] ?? 0,
      unreadSeller: map['unreadSeller'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'buyerId': buyerId,
      'buyerName': buyerName,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'listingId': listingId,
      'listingTitle': listingTitle,
      'listingImageUrl': listingImageUrl,
      'lastMessage': lastMessage,
      'lastMessageTime': Timestamp.fromDate(lastMessageTime),
      'lastMessageSenderId': lastMessageSenderId,
      'unreadBuyer': unreadBuyer,
      'unreadSeller': unreadSeller,
    };
  }

  /// Returns unread count for the given userId
  int unreadFor(String userId) {
    if (userId == buyerId) return unreadBuyer;
    if (userId == sellerId) return unreadSeller;
    return 0;
  }
}

// MessageModel removed from here - it should be in its own file