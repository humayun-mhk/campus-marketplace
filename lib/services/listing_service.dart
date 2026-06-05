// lib/services/listing_service.dart

import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/listing_model.dart';

class ListingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Cloudinary config (free, no credit card) ──────────────────────────────
  // 1. Sign up free at https://cloudinary.com
  // 2. Dashboard → Settings → Upload → Upload presets → Add preset
  // 3. Set signing mode to "Unsigned" → save → copy preset name
  static const String _cloudName    = 'dwhvw2yxd';
  static const String _uploadPreset = 'campus_marketplace';

  // ── Upload image to Cloudinary ────────────────────────────────────────────
  Future<String> uploadImage(File imageFile, String userId) async {
    try {
      final uri = Uri.parse(
          'https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..fields['folder'] = 'campus_marketplace/$userId'
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      debugPrint('⬆️ Uploading to Cloudinary: $_cloudName / $_uploadPreset');
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('📡 Cloudinary response ${response.statusCode}: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final url = data['secure_url'] as String;
        debugPrint('✅ Cloudinary URL: $url');
        return url;
      } else {
        throw Exception('Cloudinary upload failed (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Upload error: $e');
      throw Exception('Image upload failed: $e');
    }
  }

  // ── Upload image bytes (web) to Cloudinary ────────────────────────────────
  Future<String> uploadImageBytes(Uint8List imageBytes, String userId) async {
    try {
      final uri = Uri.parse(
          'https://api.cloudinary.com/v1_1/$_cloudName/image/upload');
      final base64Image = base64Encode(imageBytes);
      final response = await http.post(uri, body: {
        'file': 'data:image/jpeg;base64,$base64Image',
        'upload_preset': _uploadPreset,
        'folder': 'campus_marketplace/$userId',
      });
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['secure_url'] as String;
      } else {
        throw Exception('Cloudinary upload failed: ${response.body}');
      }
    } catch (e) {
      throw Exception('Image upload failed: $e');
    }
  }
  Future<void> addListing(ListingModel listing) async {
    await _firestore.collection('listings').add(listing.toMap());
  }

  // ── Read all listings (real-time stream) ──────────────────────────────────
  Stream<List<ListingModel>> getAllListings() {
    return _firestore
        .collection('listings')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ListingModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // ── Read listings for a specific user (real-time stream) ─────────────────
  Stream<List<ListingModel>> getUserListings(String userId) {
    return _firestore
        .collection('listings')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ListingModel.fromMap(doc.data(), doc.id))
          .toList();
      // Sort client-side so no composite index is needed
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // ── Search listings by title (case-insensitive prefix search) ────────────
  // Firestore doesn't support full-text search natively.
  // We fetch all docs and filter client-side for simplicity.
  Future<List<ListingModel>> searchListings(String query) async {
    final snapshot = await _firestore.collection('listings').get();
    final lower = query.toLowerCase();
    return snapshot.docs
        .map((doc) => ListingModel.fromMap(doc.data(), doc.id))
        .where((listing) => listing.title.toLowerCase().contains(lower))
        .toList();
  }

  Future<void> deleteListing(ListingModel listing) async {
    await _firestore.collection('listings').doc(listing.id).delete();
    // Note: ImgBB free plan doesn't support deletion via API
  }

  // ── Update listing ────────────────────────────────────────────────────────
  Future<void> updateListing(String listingId, Map<String, dynamic> data) async {
    await _firestore.collection('listings').doc(listingId).update(data);
  }
}
