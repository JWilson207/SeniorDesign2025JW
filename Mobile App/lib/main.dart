import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/start_screen.dart';
import 'screens/record_options_screen.dart';

/// Jump Box blue accent color – adjust the hex code as needed.
const Color jumpBoxBlue = Color(0xFF3498DB);

void main() {
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    systemNavigationBarColor: Colors.black, // sets the navigation bar color to black
    systemNavigationBarIconBrightness: Brightness.light, // ensures icons are white
  ));
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Use the legacy Material 2018 typography which includes headline5.
    final TextTheme legacyTextTheme = Typography.material2018().white;

    return MaterialApp(
      title: 'Jump Box Music Finder',
      theme: ThemeData(
        useMaterial3: false, // Disable Material 3 features.
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        primaryColor: jumpBoxBlue,
        colorScheme: ColorScheme.dark(
          primary: jumpBoxBlue,
          secondary: jumpBoxBlue,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.black,
          elevation: 2,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: jumpBoxBlue,
            foregroundColor: Colors.white, // Ensure button text is white globally.
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
            padding: EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
            textStyle: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          fillColor: Colors.grey[900],
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
          labelStyle: TextStyle(color: Colors.white70),
        ),
        // Use the legacy text theme which includes headline5.
        textTheme: legacyTextTheme,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => StartScreen(),
        '/records': (context) => RecordOptionsScreen(),
      },
    );
  }
}
