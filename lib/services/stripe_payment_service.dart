import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;

import '../models/listing_model.dart';

class StripePaymentException implements Exception {
  final String message;

  const StripePaymentException(this.message);

  @override
  String toString() => message;
}

class StripePaymentService {
  StripePaymentService({
    http.Client? client,
    FirebaseAuth? auth,
    String? backendBaseUrl,
  })  : _client = client ?? http.Client(),
        _auth = auth ?? FirebaseAuth.instance,
        _backendBaseUrl = backendBaseUrl ?? _defaultBackendBaseUrl;

  static const publishableKey =
      'pk_test_51TZjfTDWVkSBmBv62Fl1HQiNXGTsz6P2KPehLTS2SRbQ5Cdcq8t3d67caHTxx0EDRXq4Bj7Tv5y9CCrejJBj2mkR00sE0tVU6P';

  static const _currency = 'pkr';
  static const _merchantDisplayName = 'Campus Marketplace';

  static const _defaultBackendBaseUrl = String.fromEnvironment(
    'STRIPE_BACKEND_BASE_URL',
    defaultValue: 'https://campus-marketplace-sandy.vercel.app/api',
  );

  final http.Client _client;
  final FirebaseAuth _auth;
  final String _backendBaseUrl;

  static Future<void> initialize() async {
    if (kIsWeb) return;

    Stripe.publishableKey = publishableKey;
    Stripe.merchantIdentifier = 'merchant.com.example.campus_marketplace';
    await Stripe.instance.applySettings();
  }

  Future<PaymentResult> payForListing(ListingModel listing) async {
    if (kIsWeb) {
      throw const StripePaymentException(
        'Stripe Payment Sheet is not configured for web in this app.',
      );
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw const StripePaymentException('Please log in before paying.');
    }

    final idToken = await user.getIdToken();
    if (idToken == null) {
      throw const StripePaymentException(
        'Could not verify your login session. Please sign in again.',
      );
    }
    final paymentIntent = await _createPaymentIntent(
      idToken: idToken,
      listing: listing,
    );

    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: paymentIntent.clientSecret,
        merchantDisplayName: _merchantDisplayName,
        customerEphemeralKeySecret: paymentIntent.ephemeralKey,
        customerId: paymentIntent.customerId,
        style: ThemeMode.system,
        allowsDelayedPaymentMethods: false,
      ),
    );

    await Stripe.instance.presentPaymentSheet();

    return PaymentResult(
      paymentIntentId: paymentIntent.paymentIntentId,
      amount: listing.price,
      currency: _currency,
    );
  }

  Future<_PaymentIntentResponse> _createPaymentIntent({
    required String idToken,
    required ListingModel listing,
  }) async {
    final response = await _client.post(
      Uri.parse('$_backendBaseUrl/create-payment-intent'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode({
        'listingId': listing.id,
        'amount': _amountToSmallestUnit(listing.price),
        'currency': _currency,
      }),
    );

    Map<String, dynamic> body = {};
    if (response.body.isNotEmpty) {
      try {
        final decodedBody = jsonDecode(response.body);
        if (decodedBody is Map<String, dynamic>) {
          body = decodedBody;
        } else {
          throw const FormatException('Expected a JSON object.');
        }
      } catch (_) {
        throw StripePaymentException(
          'Payment server returned an invalid response '
          '(HTTP ${response.statusCode}). ${_responsePreview(response.body)}',
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StripePaymentException(
        body['error'] as String? ?? 'Could not create payment.',
      );
    }

    final clientSecret = body['clientSecret'] as String?;
    final paymentIntentId = body['paymentIntentId'] as String?;

    if (clientSecret == null || paymentIntentId == null) {
      throw const StripePaymentException(
        'Payment server response is missing Stripe details.',
      );
    }

    return _PaymentIntentResponse(
      clientSecret: clientSecret,
      paymentIntentId: paymentIntentId,
      customerId: body['customerId'] as String?,
      ephemeralKey: body['ephemeralKey'] as String?,
    );
  }

  int _amountToSmallestUnit(double amount) {
    final cents = (amount * 100).round();
    if (cents < 50) {
      throw const StripePaymentException(
        'Payment amount must be at least Rs. 0.50.',
      );
    }
    return cents;
  }

  String _responsePreview(String body) {
    final compactBody = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compactBody.isEmpty) return 'No response body was returned.';
    final preview = compactBody.length > 140
        ? '${compactBody.substring(0, 140)}...'
        : compactBody;
    return 'Response: $preview';
  }
}

class PaymentResult {
  final String paymentIntentId;
  final double amount;
  final String currency;

  const PaymentResult({
    required this.paymentIntentId,
    required this.amount,
    required this.currency,
  });
}

class _PaymentIntentResponse {
  final String clientSecret;
  final String paymentIntentId;
  final String? customerId;
  final String? ephemeralKey;

  const _PaymentIntentResponse({
    required this.clientSecret,
    required this.paymentIntentId,
    required this.customerId,
    required this.ephemeralKey,
  });
}
