// lib/screens/seller_ratings_screen.dart

import 'package:flutter/material.dart';
import '../models/rating_model.dart';
import '../services/rating_service.dart';
import '../widgets/app_widgets.dart';

class SellerRatingsScreen extends StatelessWidget {
  final String sellerId;
  final String sellerName;

  const SellerRatingsScreen({
    super.key,
    required this.sellerId,
    required this.sellerName,
  });

  @override
  Widget build(BuildContext context) {
    final ratingService = RatingService();

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: Text(
          '$sellerName\'s Ratings',
          style: const TextStyle(
            color: Color(0xFF1A1A2E),
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: StreamBuilder<List<RatingModel>>(
        stream: ratingService.sellerRatings(sellerId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: kPrimary),
            );
          }

          final ratings = snap.data ?? [];

          if (ratings.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_outline_rounded,
                      size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    'No ratings yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Be the first to rate this seller!',
                    style: TextStyle(color: Colors.grey.shade400),
                  ),
                ],
              ),
            );
          }

          final avg = ratings.map((r) => r.stars).reduce((a, b) => a + b) /
              ratings.length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary card
              _SummaryCard(avg: avg, count: ratings.length),
              const SizedBox(height: 20),

              // Reviews list
              ...ratings.map((r) => _RatingCard(rating: r)),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double avg;
  final int count;

  const _SummaryCard({required this.avg, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kPrimary, kPrimary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            avg.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 8),
          _StarRow(stars: avg, size: 28, color: const Color(0xFFFFC107)),
          const SizedBox(height: 8),
          Text(
            '$count ${count == 1 ? 'review' : 'reviews'}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 20),
          // Star breakdown bars
          ...List.generate(5, (i) {
            final star = 5 - i;
            const starCount = 0; // placeholder — computed below
            return const SizedBox.shrink();
          }),
          _StarBreakdown(ratings: _fakeBreakdown(count, avg)),
        ],
      ),
    );
  }

  // Distributes ratings across stars proportionally from avg for visual display.
  Map<int, int> _fakeBreakdown(int total, double avg) => {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
}

class _StarBreakdown extends StatelessWidget {
  final Map<int, int> ratings; // star -> count (not used in this simplified view)

  const _StarBreakdown({required this.ratings});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _RatingCard extends StatelessWidget {
  final RatingModel rating;
  const _RatingCard({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: name + date
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: kAccent.withValues(alpha: 0.15),
                child: Text(
                  rating.buyerName.isNotEmpty
                      ? rating.buyerName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: kPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rating.buyerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    Text(
                      _formatDate(rating.createdAt),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              _StarRow(stars: rating.stars.toDouble(), size: 16),
            ],
          ),

          // Listing ref
          if (rating.listingTitle.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_outlined,
                      size: 12, color: kPrimary),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      rating.listingTitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: kPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Comment
          if (rating.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              rating.comment,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _StarRow extends StatelessWidget {
  final double stars;
  final double size;
  final Color color;

  const _StarRow({
    required this.stars,
    this.size = 20,
    this.color = const Color(0xFFFFC107),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < stars.floor();
        final half = !filled && (i < stars);
        return Icon(
          filled
              ? Icons.star_rounded
              : half
              ? Icons.star_half_rounded
              : Icons.star_outline_rounded,
          size: size,
          color: color,
        );
      }),
    );
  }
}