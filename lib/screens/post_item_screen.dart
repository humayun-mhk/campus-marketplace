// lib/screens/post_item_screen.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/listing_model.dart';
import '../services/listing_service.dart';
import '../services/auth_service.dart';
import '../widgets/app_widgets.dart';

class PostItemScreen extends StatefulWidget {
  const PostItemScreen({super.key});

  @override
  State<PostItemScreen> createState() => _PostItemScreenState();
}

class _PostItemScreenState extends State<PostItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  final _listingService = ListingService();
  final _authService = AuthService();
  final _imagePicker = ImagePicker();

  File? _pickedImage;
  Uint8List? _pickedImageBytes; // for web
  String _selectedCategory = 'Books';
  bool _loading = false;

  static const List<String> _categories = [
    'Books',
    'Electronics',
    'Clothing',
    'Furniture',
    'Stationery',
    'Sports',
    'Food',
    'Other',
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? file = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1024,
    );
    if (file != null) {
      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        setState(() {
          _pickedImageBytes = bytes;
          _pickedImage = null;
        });
      } else {
        setState(() {
          _pickedImage = File(file.path);
          _pickedImageBytes = null;
        });
      }
    }
  }

  Future<void> _pickImageFromCamera() async {
    final XFile? file = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
      maxWidth: 1024,
    );
    if (file != null) {
      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        setState(() {
          _pickedImageBytes = bytes;
          _pickedImage = null;
        });
      } else {
        setState(() {
          _pickedImage = File(file.path);
          _pickedImageBytes = null;
        });
      }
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
              leading:
                  const Icon(Icons.photo_library_outlined, color: kPrimary),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.camera_alt_outlined, color: kPrimary),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImageFromCamera();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _postItem() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final User user = FirebaseAuth.instance.currentUser!;
      final userProfile = await _authService.getUserProfile(user.uid);
      final sellerName = userProfile?.name ?? 'Unknown';

      String imageUrl = '';

      if (kIsWeb && _pickedImageBytes != null) {
        imageUrl = await _listingService.uploadImageBytes(
            _pickedImageBytes!, user.uid);
      } else if (!kIsWeb && _pickedImage != null) {
        imageUrl = await _listingService.uploadImage(_pickedImage!, user.uid);
      }

      // Debug: show what URL was returned
      debugPrint('✅ imageUrl saved: "$imageUrl"');

      final listing = ListingModel(
        id: '',
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: double.parse(_priceCtrl.text.trim()),
        category: _selectedCategory,
        phone: _phoneCtrl.text.trim(),
        imageUrl: imageUrl,
        userId: user.uid,
        sellerName: sellerName,
        createdAt: DateTime.now(),
      );

      await _listingService.addListing(listing);

      if (!mounted) return;
      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(imageUrl.isNotEmpty
              ? 'Item posted with image ✅'
              : 'Item posted (no image — check Cloudinary settings)'),
          backgroundColor: imageUrl.isNotEmpty ? Colors.green : Colors.orange,
        ),
      );

      _titleCtrl.clear();
      _descCtrl.clear();
      _priceCtrl.clear();
      _phoneCtrl.clear();
      setState(() {
        _pickedImage = null;
        _pickedImageBytes = null;
        _selectedCategory = 'Books';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      // Show the REAL error — no more silent failures
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload error: $e'),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 8),
        ),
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
          'Post an Item',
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
              // Image picker
              GestureDetector(
                onTap: _showImageSourceSheet,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _pickedImage != null
                          ? kPrimary
                          : const Color(0xFFE0E0E0),
                      width: _pickedImage != null ? 2 : 1,
                    ),
                  ),
                  child: (_pickedImageBytes != null || _pickedImage != null)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: kIsWeb && _pickedImageBytes != null
                              ? Image.memory(_pickedImageBytes!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity)
                              : Image.file(_pickedImage!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            Text(
                              'Tap to add image',
                              style: TextStyle(
                                  color: Colors.grey.shade500, fontSize: 14),
                            ),
                          ],
                        ),
                ),
              ),

              if (_pickedImage != null || _pickedImageBytes != null)
                TextButton.icon(
                  onPressed: _showImageSourceSheet,
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Change image'),
                ),

              const SizedBox(height: 20),

              // Title
              AppTextField(
                hint: 'Item title',
                icon: Icons.title,
                controller: _titleCtrl,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Title is required' : null,
              ),

              const SizedBox(height: 16),

              // Description
              AppTextField(
                hint: 'Description (condition, details...)',
                icon: Icons.description_outlined,
                controller: _descCtrl,
                maxLines: 3,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Description is required' : null,
              ),

              const SizedBox(height: 16),

              // Price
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

              // Category dropdown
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
                              child: Row(
                                children: [
                                  const Icon(Icons.category_outlined,
                                      color: kPrimary, size: 20),
                                  const SizedBox(width: 12),
                                  Text(cat),
                                ],
                              ),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedCategory = val);
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Phone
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

              AppButton(
                label: 'Post Item',
                onPressed: _postItem,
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


