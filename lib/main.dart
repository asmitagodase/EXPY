import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseResult = await FirebaseBootstrap.initialize();
  runApp(ExpyApp(firebaseResult: firebaseResult));
}
