// lib/screens/item_details_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import '../models/listing_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/rating_service.dart';
import '../services/stripe_payment_service.dart';
import '../widgets/app_widgets.dart';
import 'chat_screen.dart';
import 'rate_seller_screen.dart';
import 'seller_ratings_screen.dart';

class ItemDetailsScreen extends StatelessWidget {
  final ListingModel listing;

  const ItemDetailsScreen({super.key, required this.listing});

  Future<void> _payForListing(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: kPrimary),
      ),
    );

    try {
      final result = await StripePaymentService().payForListing(listing);

      if (context.mounted) {
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Payment successful: ${result.paymentIntentId}',
            ),
          ),
        );
      }
    } on StripeException catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        final message = e.error.localizedMessage ??
            e.error.message ??
            'Payment was cancelled or failed.';
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    } on StripePaymentException catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(content: Text('Payment failed: $e')),
        );
      }
    }
  }

  Future<void> _openChat(BuildContext context) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to send messages.')),
      );
      return;
    }

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: kPrimary),
      ),
    );

    try {
      // Fetch buyer's user profile to get their name
      final authService = AuthService();
      final userProfile = await authService.getUserProfile(currentUser.uid);

      final buyerUser = userProfile ??
          UserModel(
            uid: currentUser.uid,
            name: currentUser.displayName ?? 'User',
            email: currentUser.email ?? '',
            studentId: '',
          );

      final chatService = ChatService();
      final chatId = await chatService.getOrCreateChat(
        listing: listing,
        currentUser: buyerUser,
      );

      if (context.mounted) {
        Navigator.pop(context); // dismiss loading

        // Fetch the chat document to pass to ChatScreen
        final chatSnap = await chatService.getChatById(chatId);
        if (chatSnap != null && context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ChatScreen(chat: chatSnap)),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // dismiss loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open chat: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isOwnListing = currentUserId == listing.userId;

    return Scaffold(
      backgroundColor: kBg,
      body: CustomScrollView(
        slivers: [
          // App bar with hero image
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: kPrimary,
            flexibleSpace: FlexibleSpaceBar(
              background: listing.imageUrl.isNotEmpty
                  ? _CloudinaryImage(url: listing.imageUrl)
                  : Container(
                      color: const Color(0xFFE8EEF7),
                      child: const Center(
                        child: Icon(Icons.image_outlined,
                            size: 60, color: Color(0xFFB0BEC5)),
                      ),
                    ),
            ),
            leading: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back, color: Color(0xFF1A1A2E)),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + Price
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          listing.title,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: kPrimary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Rs. ${listing.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Category chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: kAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.category_outlined,
                            size: 14, color: kPrimary),
                        const SizedBox(width: 4),
                        Text(
                          listing.category,
                          style: const TextStyle(
                            fontSize: 13,
                            color: kPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Description
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    listing.description,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade700,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Seller info
                  const Text(
                    'Seller Information',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 12),

                  _infoRow(Icons.person_outline, 'Seller', listing.sellerName),
                  const SizedBox(height: 8),
                  _infoRow(
                    Icons.access_time_outlined,
                    'Posted',
                    _formatDate(listing.createdAt),
                  ),

                  const SizedBox(height: 16),

                  // ── Seller Rating Widget ──────────────────────────────────
                  _SellerRatingWidget(
                    sellerId: listing.userId,
                    sellerName: listing.sellerName,
                  ),

                  const SizedBox(height: 32),

                  // ── Message Seller button (hidden for own listings) ───────
                  if (!isOwnListing)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openChat(context),
                        icon: const Icon(Icons.chat_bubble_rounded),
                        label: const Text('Message Seller'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),

                  if (!isOwnListing) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _payForListing(context),
                        icon: const Icon(Icons.payment_rounded),
                        label: Text(
                          'Pay Rs. ${listing.price.toStringAsFixed(0)}',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF111827),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],

                  // ── Rate Seller button ─────────────────────────────────────
                  if (!isOwnListing) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  RateSellerScreen(listing: listing),
                            ),
                          );
                        },
                        icon: const Icon(Icons.star_outline_rounded,
                            color: Color(0xFFFFC107)),
                        label: const Text(
                          'Rate Seller',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(
                              color: Color(0xFFFFC107), width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: kPrimary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A2E),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: Colors.grey.shade700),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

// ── Seller Rating Summary Widget ─────────────────────────────────────────────

class _SellerRatingWidget extends StatelessWidget {
  final String sellerId;
  final String sellerName;

  const _SellerRatingWidget({
    required this.sellerId,
    required this.sellerName,
  });

  @override
  Widget build(BuildContext context) {
    final ratingService = RatingService();

    return FutureBuilder<Map<String, dynamic>>(
      future: ratingService.getSellerStats(sellerId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 48,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: kPrimary),
              ),
            ),
          );
        }

        final avg = (snap.data?['avg'] as double?) ?? 0.0;
        final count = (snap.data?['count'] as int?) ?? 0;

        return GestureDetector(
          onTap: count > 0
              ? () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SellerRatingsScreen(
                        sellerId: sellerId,
                        sellerName: sellerName,
                      ),
                    ),
                  )
              : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8E8E8)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFFFC107),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: count == 0
                      ? Text(
                          'No ratings yet',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 14,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  avg.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1A1A2E),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _MiniStarRow(stars: avg),
                              ],
                            ),
                            Text(
                              '$count ${count == 1 ? 'review' : 'reviews'}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                ),
                if (count > 0)
                  Icon(Icons.chevron_right,
                      color: Colors.grey.shade400, size: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniStarRow extends StatelessWidget {
  final double stars;

  const _MiniStarRow({required this.stars});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < stars.floor();
        final half = !filled && i < stars;
        return Icon(
          filled
              ? Icons.star_rounded
              : half
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
          size: 14,
          color: const Color(0xFFFFC107),
        );
      }),
    );
  }
}

// ── Cloudinary image loader ───────────────────────────────────────────────────

class _CloudinaryImage extends StatefulWidget {
  final String url;
  const _CloudinaryImage({required this.url});

  @override
  State<_CloudinaryImage> createState() => _CloudinaryImageState();
}

class _CloudinaryImageState extends State<_CloudinaryImage> {
  late Future<http.Response> _future;

  @override
  void initState() {
    super.initState();
    _future = http.get(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<http.Response>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Container(
            color: const Color(0xFFE8EEF7),
            child: const Center(
              child: CircularProgressIndicator(color: kPrimary),
            ),
          );
        }
        if (snap.hasData && snap.data!.statusCode == 200) {
          return Image.memory(
            snap.data!.bodyBytes,
            fit: BoxFit.cover,
            width: double.infinity,
          );
        }
        return Container(
          color: const Color(0xFFE8EEF7),
          child: const Center(
            child:
                Icon(Icons.image_outlined, size: 60, color: Color(0xFFB0BEC5)),
          ),
        );
      },
    );
  }
}
