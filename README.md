# robotic_arm

Robotic Arm IoT example by user BLE and firebase realtime db.

UI using joystick. Open [here](https://github.com/sasmitadn/robotic_arm_esp32_sketch) for code ESP32

## Getting Started

Make firebase_options.dart at /lib folder, follow this syntax and fill all key:
```dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaxxx-xxx',
    appId: '1:111:web:xxx',
    messagingSenderId: '111',
    projectId: 'project-be237',
    authDomain: 'project-be237.firebaseapp.com',
    databaseURL: 'https://project-be237-default-rtdb.firebaseio.com',
    storageBucket: 'project-be237.firebasestorage.app',
    measurementId: 'G-XXXX',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaxxx',
    appId: '1:111:android:xxx',
    messagingSenderId: '306792353732',
    projectId: 'project-be237',
    databaseURL: 'https://project-be237-default-rtdb.firebaseio.com',
    storageBucket: 'project-be237.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaxxx',
    appId: '1:111:ios:xxx',
    messagingSenderId: '306792353732',
    projectId: 'project-be237',
    databaseURL: 'https://project-be237-default-rtdb.firebaseio.com',
    storageBucket: 'project-be237.firebasestorage.app',
    iosBundleId: 'com.example.roboticArm',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaxxx',
    appId: '1:111:ios:xxx',
    messagingSenderId: '111',
    projectId: 'project-be237',
    databaseURL: 'https://project-be237-default-rtdb.firebaseio.com',
    storageBucket: 'project-be237.firebasestorage.app',
    iosBundleId: 'com.example.roboticArm',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaxxx-xxx',
    appId: '1:111:web:xxx',
    messagingSenderId: '111',
    projectId: 'project-be237',
    authDomain: 'project-be237.firebaseapp.com',
    databaseURL: 'https://project-be237-default-rtdb.firebaseio.com',
    storageBucket: 'project-be237.firebasestorage.app',
    measurementId: 'G-XXX',
  );
}

```
