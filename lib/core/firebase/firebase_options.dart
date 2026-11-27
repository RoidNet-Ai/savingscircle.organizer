import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';

/// Firebase client configuration for project roidnet-ai. These are
/// client identifiers, not secrets.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      Platform.isIOS ? ios : android;

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBd4cWqWMPWIFihgPPLyaGd1UVaItIOKrc',
    appId: '1:459387466843:android:d4773af2288ea14caafb7e',
    messagingSenderId: '459387466843',
    projectId: 'roidnet-ai',
    storageBucket: 'roidnet-ai.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCxPfRUA0upciHGmzX0tLPSfyT_3fcxisk',
    appId: '1:459387466843:ios:9fe82f213821e8b7aafb7e',
    messagingSenderId: '459387466843',
    projectId: 'roidnet-ai',
    storageBucket: 'roidnet-ai.firebasestorage.app',
    iosBundleId: 'com.roidnet.savingscircle.organizer',
  );
}
