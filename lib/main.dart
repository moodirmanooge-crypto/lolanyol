// ════════════════════════════════════════════════════════════
//  LOLNYOL — Global Marketplace & Technology Company
//  Everything in one place.  (Android + iOS · Flutter · Firebase)
// ════════════════════════════════════════════════════════════
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'firebase_options.dart';
import 'screens/root_gate.dart';
import 'services/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('LOLNYOL — Firebase error:\n\n$e',
                textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF800020), fontSize: 16)),
          ),
        ),
      ),
    ));
    return;
  }
  try {
    await PushService.init(); // 🔔 notifications
  } catch (_) {}
  runApp(const LolnyolApp());
}

class LolnyolApp extends StatelessWidget {
  const LolnyolApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'LOLNYOL',
        debugShowCheckedModeBanner: false,
        theme: LTheme.light,
        navigatorKey: PushService.navigatorKey,
        scaffoldMessengerKey: PushService.messengerKey,
        home: const RootGate(),
      );
}
