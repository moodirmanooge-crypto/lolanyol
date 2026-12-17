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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  runApp(const LolnyolApp());
}

class LolnyolApp extends StatelessWidget {
  const LolnyolApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'LOLNYOL',
        debugShowCheckedModeBanner: false,
        theme: LTheme.light,
        home: const RootGate(),
      );
}
