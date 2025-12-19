import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/login_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SmartFruitApp());
}

class SmartFruitApp extends StatelessWidget {
  const SmartFruitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartFruit',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),

        scaffoldBackgroundColor: Colors.white,

        // COLOR OF CURSOR IN TEXTFIELDS
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: Colors.green,
          selectionColor: Color(0x4428A745),
          selectionHandleColor: Colors.green,
        ),

        // GLOBAL TEXT FIELD STYLE
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: const TextStyle(color: Colors.green),
          floatingLabelStyle: const TextStyle(color: Colors.green),
          prefixIconColor: Colors.green,

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.green, width: 1.4),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.green, width: 2),
          ),

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),

        // BUTTONS THEME
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(fontSize: 18),
          ),
        ),
      ),

      home: const LoginScreen(),
    );
  }
}
