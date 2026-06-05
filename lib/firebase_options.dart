// ─────────────────────────────────────────────────────────────────────────────
// firebase_options.dart
//
// HOW TO GENERATE THIS FILE:
//   1. Install FlutterFire CLI:   dart pub global activate flutterfire_cli
//   2. Run:                       flutterfire configure
//   3. Select your Firebase project and platforms (Android / iOS).
//   4. The CLI will overwrite this file with your real config values.
//
// DO NOT commit real API keys to public repositories.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAZ0Dq2xjm7wDoTsDfRte0R9rLRhJGNhvo',
    appId: '1:81465410172:web:35708df6a92633fc2cfff9',
    messagingSenderId: '81465410172',
    projectId: 'first-mhk',
    authDomain: 'first-mhk.firebaseapp.com',
    storageBucket: 'first-mhk.firebasestorage.app',
    measurementId: 'G-2R2Y1NEMHW',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCWI6AKkBQxfyrOmfpqjYMLGVr084Ozuj0',
    appId: '1:81465410172:android:e605aaf3c87d2b812cfff9',
    messagingSenderId: '81465410172',
    projectId: 'first-mhk',
    storageBucket: 'first-mhk.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAZ0Dq2xjm7wDoTsDfRte0R9rLRhJGNhvo',
    appId: '1:81465410172:ios:e605aaf3c87d2b812cfff9',
    messagingSenderId: '81465410172',
    projectId: 'first-mhk',
    storageBucket: 'first-mhk.firebasestorage.app',
    iosBundleId: 'com.example.campusMarketplace',
  );
}
