// lib/screens/rate_seller_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/listing_model.dart';
import '../models/rating_model.dart';
import '../services/rating_service.dart';
import '../services/auth_service.dart';
import '../widgets/app_widgets.dart';

class RateSellerScreen extends StatefulWidget {
  final ListingModel listing;

  const RateSellerScreen({super.key, required this.listing});

  @override
  State<RateSellerScreen> createState() => _RateSellerScreenState();
}

class _RateSellerScreenState extends State<RateSellerScreen> {
  final _ratingService = RatingService();
  final _authService = AuthService();
  final _commentCtrl = TextEditingController();

  int _selectedStars = 5;
  bool _loading = false;
  bool _alreadyRated = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkIfAlreadyRated();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkIfAlreadyRated() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final rated = await _ratingService.hasRated(
      buyerId: uid,
      listingId: widget.listing.id,
    );
    if (mounted) setState(() { _alreadyRated = rated; _checking = false; });
  }

  Future<void> _submit() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _loading = true);

    try {
      final userProfile = await _authService.getUserProfile(uid);
      final buyerName = userProfile?.name ?? 'Anonymous';

      final rating = RatingModel(
        id: '',
        sellerId: widget.listing.userId,
        buyerId: uid,
        buyerName: buyerName,
        listingId: widget.listing.id,
        listingTitle: widget.listing.title,
        stars: _selectedStars,
        comment: _commentCtrl.text.trim(),
        createdAt: DateTime.now(),
      );

      await _ratingService.submitRating(rating);

      if (!mounted) return;
      setState(() { _loading = false; _alreadyRated = true; });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rating submitted! Thank you ✅'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: const Text(
          'Rate Seller',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: _checking
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _alreadyRated
          ? _alreadyRatedBody()
          : _ratingForm(),
    );
  }

  Widget _alreadyRatedBody() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle_outline,
                  size: 64, color: Colors.green.shade600),
            ),
            const SizedBox(height: 24),
            const Text(
              'Already Rated',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You have already submitted a rating for this listing.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
            ),
            const SizedBox(height: 32),
            AppButton(
              label: 'Go Back',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ratingForm() {
    // FIX 1: resolve seller name — fall back to sellerName field, then 'Seller'
    final sellerDisplay = (widget.listing.sellerName.trim().isNotEmpty)
        ? widget.listing.sellerName
        : 'Seller';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Listing info card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.storefront_outlined, color: kPrimary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.listing.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF1A1A2E),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      // FIX 1: show resolved seller name, never "Unknown"
                      Text(
                        'Seller: $sellerDisplay',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Star selector
          const Text(
            'How was your experience?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 16),

          // FIX 2: use LayoutBuilder so stars never overflow on narrow screens
          LayoutBuilder(
            builder: (context, constraints) {
              final starSize = ((constraints.maxWidth - 48) / 5).clamp(36.0, 56.0);
              final selectedSize = (starSize + 8).clamp(40.0, 64.0);

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  final isSelected = star <= _selectedStars;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedStars = star),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        isSelected
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: isSelected ? selectedSize : starSize,
                        color: isSelected
                            ? const Color(0xFFFFC107)
                            : Colors.grey.shade300,
                      ),
                    ),
                  );
                }),
              );
            },
          ),

          const SizedBox(height: 8),
          Center(
            child: Text(
              _starLabel(_selectedStars),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _starColor(_selectedStars),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Comment
          const Text(
            'Leave a comment (optional)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE0E0E0)),
            ),
            child: TextField(
              controller: _commentCtrl,
              maxLines: 4,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: 'e.g. Great seller, item was exactly as described!',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                contentPadding: const EdgeInsets.all(16),
                border: InputBorder.none,
                counterStyle: TextStyle(color: Colors.grey.shade400),
              ),
            ),
          ),

          const SizedBox(height: 32),

          AppButton(
            label: 'Submit Rating',
            onPressed: _submit,
            loading: _loading,
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _starLabel(int stars) {
    switch (stars) {
      case 1: return 'Poor 😞';
      case 2: return 'Fair 😐';
      case 3: return 'Good 🙂';
      case 4: return 'Very Good 😊';
      case 5: return 'Excellent! 🌟';
      default: return '';
    }
  }

  Color _starColor(int stars) {
    if (stars <= 2) return Colors.red.shade400;
    if (stars == 3) return Colors.orange.shade400;
    return Colors.green.shade600;
  }
}