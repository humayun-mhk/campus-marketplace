// lib/services/chat_service.dart

import 'dart:async'; // Add this import for StreamController
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/chat_model.dart';
import '../models/listing_model.dart';
import '../models/user_model.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // ── Create or fetch an existing chat for this buyer+listing ──────────────

  /// Opens (or creates) a chat between the current user (buyer) and the seller.
  /// Returns the chatId.
  Future<String> getOrCreateChat({
    required ListingModel listing,
    required UserModel currentUser,
  }) async {
    try {
      debugPrint('🔍 Getting or creating chat for listing: ${listing.id}');
      debugPrint('   Buyer: ${currentUser.uid} (${currentUser.name})');
      debugPrint('   Seller: ${listing.userId} (${listing.sellerName})');

      // Check if current user is the seller (can't chat with themselves)
      if (currentUser.uid == listing.userId) {
        throw Exception('You cannot chat with yourself');
      }

      // Query for an existing chat on this listing between these two users
      final existing = await _firestore
          .collection('chats')
          .where('buyerId', isEqualTo: currentUser.uid)
          .where('listingId', isEqualTo: listing.id)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        debugPrint('✅ Found existing chat: ${existing.docs.first.id}');
        return existing.docs.first.id;
      }

      // Also check if chat exists with buyer/seller reversed
      final existingReverse = await _firestore
          .collection('chats')
          .where('sellerId', isEqualTo: currentUser.uid)
          .where('listingId', isEqualTo: listing.id)
          .limit(1)
          .get();

      if (existingReverse.docs.isNotEmpty) {
        debugPrint('✅ Found existing chat (reverse): ${existingReverse.docs.first.id}');
        return existingReverse.docs.first.id;
      }

      debugPrint('📝 Creating new chat...');

      // Create a new chat document
      final chat = ChatModel(
        id: '',
        buyerId: currentUser.uid,
        buyerName: currentUser.name,
        sellerId: listing.userId,
        sellerName: listing.sellerName,
        listingId: listing.id,
        listingTitle: listing.title,
        listingImageUrl: listing.imageUrl,
        lastMessage: '',
        lastMessageTime: DateTime.now(),
        lastMessageSenderId: '',
        unreadBuyer: 0,
        unreadSeller: 0,
      );

      final doc = await _firestore.collection('chats').add(chat.toMap());
      debugPrint('✅ New chat created with ID: ${doc.id}');
      return doc.id;

    } catch (e) {
      debugPrint('❌ Error in getOrCreateChat: $e');
      rethrow;
    }
  }

  // ── Get chat by ID ────────────────────────────────────────────────────────

  /// Fetch a single chat document by its ID
  Future<ChatModel?> getChatById(String chatId) async {
    try {
      debugPrint('🔍 Fetching chat by ID: $chatId');
      final doc = await _firestore.collection('chats').doc(chatId).get();
      if (doc.exists) {
        debugPrint('✅ Chat found: ${doc.id}');
        return ChatModel.fromMap(doc.data()!, doc.id);
      }
      debugPrint('⚠️ Chat not found: $chatId');
      return null;
    } catch (e) {
      debugPrint('❌ Error getting chat: $e');
      return null;
    }
  }

  // ── Send a message ────────────────────────────────────────────────────────

  Future<void> sendMessage({
    required String chatId,
    required String text,
    required String senderId,
    required String receiverId,
    required bool senderIsBuyer,
  }) async {
    try {
      // Validate inputs
      if (text.trim().isEmpty) {
        throw Exception('Message cannot be empty');
      }
      if (senderId == receiverId) {
        throw Exception('Cannot send message to yourself');
      }

      debugPrint('📤 Sending message...');
      debugPrint('   ChatId: $chatId');
      debugPrint('   SenderId: $senderId');
      debugPrint('   ReceiverId: $receiverId');
      debugPrint('   SenderIsBuyer: $senderIsBuyer');
      debugPrint('   Message text: ${text.length > 50 ? '${text.substring(0, 50)}...' : text}');

      final batch = _firestore.batch();

      // Add message to subcollection
      final msgRef = _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc();

      final message = MessageModel(
        id: msgRef.id,
        senderId: senderId,
        text: text.trim(),
        timestamp: DateTime.now(),
        isRead: false,
      );

      batch.set(msgRef, message.toMap());
      debugPrint('✅ Message document created: ${msgRef.id}');

      // Update chat metadata + increment unread for the receiver
      final chatRef = _firestore.collection('chats').doc(chatId);
      final unreadField = senderIsBuyer ? 'unreadSeller' : 'unreadBuyer';

      debugPrint('📊 Updating unread field: $unreadField (incrementing by 1)');

      batch.update(chatRef, {
        'lastMessage': text.trim(),
        'lastMessageTime': Timestamp.fromDate(message.timestamp),
        'lastMessageSenderId': senderId,
        unreadField: FieldValue.increment(1),
      });

      await batch.commit();
      debugPrint('✅ Batch commit successful - message sent!');

    } catch (e) {
      debugPrint('❌ Error sending message: $e');
      rethrow;
    }
  }

  // ── Stream messages for a chat ────────────────────────────────────────────

  Stream<List<MessageModel>> getMessages(String chatId) {
    debugPrint('📡 Setting up message stream for chat: $chatId');
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .handleError((error) {
      debugPrint('❌ Error in messages stream: $error');
      return <MessageModel>[];
    })
        .map((snap) {
      debugPrint('📨 Received ${snap.docs.length} messages for chat $chatId');
      return snap.docs.map((d) => MessageModel.fromMap(d.data(), d.id)).toList();
    });
  }

  // ── Stream all chats for the current user (Simple version - RECOMMENDED) ──

  Stream<List<ChatModel>> getMyChats(String userId) {
    debugPrint('🔍 Fetching chats for user: $userId');

    return _firestore
        .collection('chats')
        .where(Filter.or(
      Filter('buyerId', isEqualTo: userId),
      Filter('sellerId', isEqualTo: userId),
    ))
        .snapshots()
        .handleError((error) {
      debugPrint('❌ Error in chats stream: $error');
      return <QuerySnapshot<Map<String, dynamic>>>[];
    })
        .map((snap) {
      debugPrint('📨 Found ${snap.docs.length} total chats for user $userId');
      var chats = snap.docs.map((d) => ChatModel.fromMap(d.data(), d.id)).toList();

      // Sort client-side (newest first) - no index needed
      chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));

      // Log unread counts for debugging
      for (final chat in chats) {
        final unread = chat.unreadFor(userId);
        if (unread > 0) {
          debugPrint('   📬 Chat ${chat.id} has $unread unread messages');
        }
      }

      return chats;
    });
  }

  // ── Alternative: Get chats using two separate queries (no OR needed) ─────

  Stream<List<ChatModel>> getMyChatsAlternative(String userId) {
    debugPrint('🔍 Fetching chats for user (alternative): $userId');

    final controller = StreamController<List<ChatModel>>();
    final Map<String, ChatModel> chatMap = {};

    void updateAndSend() {
      final chats = chatMap.values.toList();
      chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
      controller.add(chats);
    }

    // Query chats where user is buyer
    _firestore
        .collection('chats')
        .where('buyerId', isEqualTo: userId)
        .snapshots()
        .listen((snapshot) {
      for (final doc in snapshot.docs) {
        final chat = ChatModel.fromMap(doc.data(), doc.id);
        chatMap[chat.id] = chat;
      }
      updateAndSend();
    }, onError: (error) {
      debugPrint('❌ Error in buyer chats: $error');
      controller.addError(error);
    });

    // Query chats where user is seller
    _firestore
        .collection('chats')
        .where('sellerId', isEqualTo: userId)
        .snapshots()
        .listen((snapshot) {
      for (final doc in snapshot.docs) {
        final chat = ChatModel.fromMap(doc.data(), doc.id);
        chatMap[chat.id] = chat;
      }
      updateAndSend();
    }, onError: (error) {
      debugPrint('❌ Error in seller chats: $error');
      controller.addError(error);
    });

    return controller.stream;
  }

  // ── Total unread count for badge ─────────────────────────────────────────

  Stream<int> getTotalUnread(String userId) {
    debugPrint('🔔 Setting up unread count stream for user: $userId');
    return getMyChats(userId).map((chats) {
      int total = 0;
      for (final chat in chats) {
        final unread = chat.unreadFor(userId);
        if (unread > 0) {
          debugPrint('   Chat ${chat.id} has $unread unread messages');
          total += unread;
        }
      }
      debugPrint('🔔 Total unread count: $total');
      return total;
    }).handleError((error) {
      debugPrint('❌ Error calculating unread count: $error');
      return 0;
    });
  }

  // ── Mark messages as read ────────────────────────────────────────────────

  Future<void> markAsRead({
    required String chatId,
    required String userId,
    required bool userIsBuyer,
  }) async {
    try {
      debugPrint('👁️ Marking messages as read in chat: $chatId');
      debugPrint('   UserId: $userId');
      debugPrint('   UserIsBuyer: $userIsBuyer');

      final chatRef = _firestore.collection('chats').doc(chatId);
      final unreadField = userIsBuyer ? 'unreadBuyer' : 'unreadSeller';

      // First check current unread count
      final chatDoc = await chatRef.get();
      if (chatDoc.exists) {
        final currentUnread = chatDoc.data()?[unreadField] ?? 0;
        debugPrint('📊 Current unread count: $currentUnread');
      }

      // Reset unread counter for this user
      await chatRef.update({unreadField: 0});
      debugPrint('✅ Reset unread counter for field: $unreadField');

      // Mark all unread messages from the other party as read
      final unreadMessages = await chatRef
          .collection('messages')
          .where('senderId', isNotEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      debugPrint('📬 Found ${unreadMessages.docs.length} unread messages to mark as read');

      if (unreadMessages.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in unreadMessages.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
      debugPrint('✅ Marked ${unreadMessages.docs.length} messages as read');

    } catch (e) {
      debugPrint('❌ Error marking messages as read: $e');
      rethrow;
    }
  }

  // ── Delete a chat (and its messages) ─────────────────────────────────────

  Future<void> deleteChat(String chatId) async {
    try {
      debugPrint('🗑️ Deleting chat: $chatId');

      // Delete all messages first (subcollection)
      final messages = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get();

      debugPrint('📬 Found ${messages.docs.length} messages to delete');

      final batch = _firestore.batch();
      for (final doc in messages.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(_firestore.collection('chats').doc(chatId));
      await batch.commit();

      debugPrint('✅ Chat and all messages deleted successfully');

    } catch (e) {
      debugPrint('❌ Error deleting chat: $e');
      rethrow;
    }
  }

  // ── Check if user is part of a chat ──────────────────────────────────────

  Future<bool> isUserInChat(String chatId, String userId) async {
    try {
      final chat = await getChatById(chatId);
      if (chat == null) return false;
      return chat.buyerId == userId || chat.sellerId == userId;
    } catch (e) {
      debugPrint('❌ Error checking user in chat: $e');
      return false;
    }
  }

  // ── Get chat by listing and users ────────────────────────────────────────

  Future<ChatModel?> getChatByListingAndUsers({
    required String listingId,
    required String buyerId,
    required String sellerId,
  }) async {
    try {
      debugPrint('🔍 Looking for chat: listing=$listingId, buyer=$buyerId, seller=$sellerId');

      final query = await _firestore
          .collection('chats')
          .where('listingId', isEqualTo: listingId)
          .where('buyerId', isEqualTo: buyerId)
          .where('sellerId', isEqualTo: sellerId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        debugPrint('✅ Found existing chat: ${query.docs.first.id}');
        return ChatModel.fromMap(query.docs.first.data(), query.docs.first.id);
      }

      debugPrint('⚠️ No existing chat found');
      return null;

    } catch (e) {
      debugPrint('❌ Error finding chat: $e');
      return null;
    }
  }

  // ── Get recent chats (limited) ───────────────────────────────────────────

  Future<List<ChatModel>> getRecentChats(String userId, {int limit = 20}) async {
    try {
      debugPrint('📋 Fetching recent $limit chats for user: $userId');

      final snapshot = await _firestore
          .collection('chats')
          .where(Filter.or(
        Filter('buyerId', isEqualTo: userId),
        Filter('sellerId', isEqualTo: userId),
      ))
          .limit(limit)
          .get();

      var chats = snapshot.docs
          .map((doc) => ChatModel.fromMap(doc.data(), doc.id))
          .toList();

      chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));

      debugPrint('✅ Found ${chats.length} recent chats');
      return chats;

    } catch (e) {
      debugPrint('❌ Error fetching recent chats: $e');
      return [];
    }
  }
}