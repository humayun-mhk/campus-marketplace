// lib/screens/edit_listing_screen.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/listing_model.dart';
import '../services/listing_service.dart';
import '../widgets/app_widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EditListingScreen extends StatefulWidget {
  final ListingModel listing;

  const EditListingScreen({super.key, required this.listing});

  @override
  State<EditListingScreen> createState() => _EditListingScreenState();
}

class _EditListingScreenState extends State<EditListingScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _listingService = ListingService();
  final _imagePicker    = ImagePicker();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _phoneCtrl;

  late String _selectedCategory;
  late String _currentImageUrl; // existing Cloudinary URL

  File?      _newImageFile;   // Android/iOS new pick
  Uint8List? _newImageBytes;  // Web new pick

  bool _loading = false;

  static const List<String> _categories = [
    'Books', 'Electronics', 'Clothing', 'Furniture',
    'Stationery', 'Sports', 'Food', 'Other',
  ];

  @override
  void initState() {
    super.initState();
    // Pre-fill all fields from existing listing
    _titleCtrl        = TextEditingController(text: widget.listing.title);
    _descCtrl         = TextEditingController(text: widget.listing.description);
    _priceCtrl        = TextEditingController(text: widget.listing.price.toStringAsFixed(0));
    _phoneCtrl        = TextEditingController(text: widget.listing.phone);
    _selectedCategory = widget.listing.category;
    _currentImageUrl  = widget.listing.imageUrl;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  // ── Image picking ─────────────────────────────────────────────────────────

  Future<void> _pickImage(ImageSource source) async {
    final XFile? file = await _imagePicker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 1024,
    );
    if (file == null) return;

    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      setState(() {
        _newImageBytes = bytes;
        _newImageFile  = null;
      });
    } else {
      setState(() {
        _newImageFile  = File(file.path);
        _newImageBytes = null;
      });
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: kPrimary),
              title: const Text('Choose from Gallery'),
              onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: kPrimary),
              title: const Text('Take a Photo'),
              onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); },
            ),
            if (_currentImageUrl.isNotEmpty || _newImageFile != null || _newImageBytes != null)
              ListTile(
                leading: const Icon(Icons.hide_image_outlined, color: Colors.red),
                title: const Text('Remove image', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _currentImageUrl = '';
                    _newImageFile    = null;
                    _newImageBytes   = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  // ── Save ──────────────────────────────────────────────────────────────────

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      String imageUrl = _currentImageUrl; // default: keep existing

      final userId = FirebaseAuth.instance.currentUser!.uid;

      // Upload new image if user picked one
      if (kIsWeb && _newImageBytes != null) {
        imageUrl = await _listingService.uploadImageBytes(_newImageBytes!, userId);
        debugPrint('✅ New image uploaded (web): $imageUrl');
      } else if (!kIsWeb && _newImageFile != null) {
        imageUrl = await _listingService.uploadImage(_newImageFile!, userId);
        debugPrint('✅ New image uploaded (android): $imageUrl');
      }

      await _listingService.updateListing(widget.listing.id, {
        'title':       _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'price':       double.parse(_priceCtrl.text.trim()),
        'category':    _selectedCategory,
        'phone':       _phoneCtrl.text.trim(),
        'imageUrl':    imageUrl,
      });

      if (!mounted) return;
      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing updated ✅'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(); // go back to My Listings
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving: $e'),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Determine what to show in the image preview box
    final bool hasNewImage = _newImageFile != null || _newImageBytes != null;
    final bool hasAnyImage = hasNewImage || _currentImageUrl.isNotEmpty;

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: const Text(
          'Edit Listing',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Image preview / picker ──────────────────────────────────
              GestureDetector(
                onTap: _showImageSourceSheet,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasAnyImage ? kPrimary : const Color(0xFFE0E0E0),
                      width: hasAnyImage ? 2 : 1,
                    ),
                  ),
                  child: hasAnyImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Show new pick preview OR existing URL
                              if (hasNewImage)
                                kIsWeb && _newImageBytes != null
                                    ? Image.memory(_newImageBytes!,
                                        fit: BoxFit.cover)
                                    : Image.file(_newImageFile!,
                                        fit: BoxFit.cover)
                              else
                                _NetworkImageWidget(url: _currentImageUrl),

                              // Edit overlay badge
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.edit, color: Colors.white, size: 14),
                                      SizedBox(width: 4),
                                      Text('Change',
                                          style: TextStyle(
                                              color: Colors.white, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            Text('Tap to add image',
                                style: TextStyle(
                                    color: Colors.grey.shade500, fontSize: 14)),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Title ───────────────────────────────────────────────────
              AppTextField(
                hint: 'Item title',
                icon: Icons.title,
                controller: _titleCtrl,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Title is required' : null,
              ),

              const SizedBox(height: 16),

              // ── Description ─────────────────────────────────────────────
              AppTextField(
                hint: 'Description (condition, details...)',
                icon: Icons.description_outlined,
                controller: _descCtrl,
                maxLines: 3,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Description is required' : null,
              ),

              const SizedBox(height: 16),

              // ── Price ────────────────────────────────────────────────────
              AppTextField(
                hint: 'Price (Rs.)',
                icon: Icons.currency_rupee,
                controller: _priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Price is required';
                  if (double.tryParse(v) == null) return 'Enter a valid price';
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // ── Category ─────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down, color: kPrimary),
                    items: _categories
                        .map((cat) => DropdownMenuItem(
                              value: cat,
                              child: Row(children: [
                                const Icon(Icons.category_outlined,
                                    color: kPrimary, size: 20),
                                const SizedBox(width: 12),
                                Text(cat),
                              ]),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Phone ─────────────────────────────────────────────────────
              AppTextField(
                hint: 'Phone number (e.g. 03001234567)',
                icon: Icons.phone_outlined,
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Phone is required';
                  if (v.length < 10) return 'Enter a valid phone number';
                  return null;
                },
              ),

              const SizedBox(height: 32),

              // ── Save button ───────────────────────────────────────────────
              AppButton(
                label: 'Save Changes',
                onPressed: _saveChanges,
                loading: _loading,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helper: loads existing Cloudinary image via http bytes ────────────────────
class _NetworkImageWidget extends StatefulWidget {
  final String url;
  const _NetworkImageWidget({required this.url});

  @override
  State<_NetworkImageWidget> createState() => _NetworkImageWidgetState();
}

class _NetworkImageWidgetState extends State<_NetworkImageWidget> {
  late Future<List<int>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<List<int>> _fetch() async {
    final response = await HttpClient().getUrl(Uri.parse(widget.url))
        .then((req) => req.close());
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
    }
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<int>>(
      future: _future,
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
              child: CircularProgressIndicator(color: kPrimary));
        }
        if (snap.hasData) {
          return Image.memory(
            Uint8List.fromList(snap.data!),
            fit: BoxFit.cover,
            width: double.infinity,
          );
        }
        return const Center(
            child: Icon(Icons.broken_image_outlined,
                size: 48, color: Color(0xFFB0BEC5)));
      },
    );
  }
}
