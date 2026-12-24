import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

// قيم google-services.json. ليست سرية، والحماية تأتي من firestore.rules
const _android = FirebaseOptions(
  apiKey: 'AIzaSyDa-POBP-UXrcLgZcW3sdpS2eavdOyJ4TM',
  appId: '1:1080141459572:android:49274aea4a25440587a121',
  messagingSenderId: '1080141459572',
  projectId: 'booking-advisor-6ddf9',
  storageBucket: 'booking-advisor-6ddf9.firebasestorage.app',
);

// من ملف GoogleService-Info.plist بعد إضافة تطبيق iOS بمشروع Firebase
const _iosAppId = ''; // GOOGLE_APP_ID
const _iosApiKey = ''; // API_KEY

bool get firebaseReady =>
    defaultTargetPlatform != TargetPlatform.iOS ||
    (_iosAppId.isNotEmpty && _iosApiKey.isNotEmpty);

FirebaseOptions get firebaseOptions =>
    defaultTargetPlatform != TargetPlatform.iOS
        ? _android
        : FirebaseOptions(
            apiKey: _iosApiKey,
            appId: _iosAppId,
            messagingSenderId: _android.messagingSenderId,
            projectId: _android.projectId,
            storageBucket: _android.storageBucket,
            iosBundleId: 'com.bookingadvisor.tawilati',
          );
