// lib/screens/my_listings_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../models/listing_model.dart';
import '../services/listing_service.dart';
import '../widgets/app_widgets.dart';
import 'item_details_screen.dart';
import 'edit_listing_screen.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  final _listingService = ListingService();
  final String _userId = FirebaseAuth.instance.currentUser!.uid;

  Future<void> _confirmDelete(ListingModel listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Listing'),
        content: Text(
            'Are you sure you want to delete "${listing.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _listingService.deleteListing(listing);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Listing deleted.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting: $e'),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      }
    }
  }

  void _openEdit(ListingModel listing) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditListingScreen(listing: listing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: const Text(
          'My Listings',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: StreamBuilder<List<ListingModel>>(
        stream: _listingService.getUserListings(_userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final listings = snapshot.data ?? [];
          if (listings.isEmpty) {
            return const EmptyState(
              message:
                  "You haven't posted anything yet.\nTap 'Post Item' to get started!",
              icon: Icons.inventory_2_outlined,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: listings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return _MyListingTile(
                listing: listings[index],
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ItemDetailsScreen(listing: listings[index]),
                )),
                onEdit: () => _openEdit(listings[index]),
                onDelete: () => _confirmDelete(listings[index]),
              );
            },
          );
        },
      ),
    );
  }
}

// ── Tile as StatefulWidget so image Future is stable ─────────────────────────
class _MyListingTile extends StatefulWidget {
  final ListingModel listing;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MyListingTile({
    required this.listing,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_MyListingTile> createState() => _MyListingTileState();
}

class _MyListingTileState extends State<_MyListingTile> {
  Future<http.Response>? _imageFuture;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(_MyListingTile old) {
    super.didUpdateWidget(old);
    if (old.listing.imageUrl != widget.listing.imageUrl) _loadImage();
  }

  void _loadImage() {
    final url = widget.listing.imageUrl;
    _imageFuture = url.isNotEmpty ? http.get(Uri.parse(url)) : null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              // ── Thumbnail ───────────────────────────────────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _imageFuture == null
                    ? _placeholder()
                    : FutureBuilder<http.Response>(
                        future: _imageFuture,
                        builder: (_, snap) {
                          if (snap.connectionState != ConnectionState.done) {
                            return _loadingBox();
                          }
                          if (snap.hasData && snap.data!.statusCode == 200) {
                            return Image.memory(
                              snap.data!.bodyBytes,
                              width: 65,
                              height: 65,
                              fit: BoxFit.cover,
                            );
                          }
                          return _placeholder();
                        },
                      ),
              ),

              const SizedBox(width: 12),

              // ── Text ─────────────────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.listing.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Rs. ${widget.listing.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      widget.listing.category,
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 12),
                    ),
                  ],
                ),
              ),

              // ── Edit + Delete buttons ────────────────────────────────────
              Column(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: kPrimary),
                    onPressed: widget.onEdit,
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: widget.onDelete,
                    tooltip: 'Delete',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        width: 65,
        height: 65,
        color: const Color(0xFFE8EEF7),
        child: const Icon(Icons.image_outlined,
            size: 28, color: Color(0xFFB0BEC5)),
      );

  Widget _loadingBox() => Container(
        width: 65,
        height: 65,
        color: const Color(0xFFE8EEF7),
        child: const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary),
          ),
        ),
      );
}
