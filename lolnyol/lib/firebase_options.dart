// ⚠️ FILE-KAN WAXAA BEDDELAYA:  flutterfire configure
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project=<lolnyol-firebase-project-id>
//
// Amarkaas ayaa file-kan si toos ah ugu qoraya furayaasha Android + iOS.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
        'LOLNYOL: Firebase weli lama xirin. Orod: flutterfire configure',
      );
}
