import 'package:flutter/material.dart';
import 'package:vigo/API/loginReposiratory.dart';
import 'package:vigo/Dashboard/View/dashboardScreen.dart';
import 'package:vigo/Login/View/loginScreen.dart';

/// The first screen. Opens the dashboard when the user is still logged in,
/// otherwise the login screen.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  // Checked once, when the app opens or after a logout.
  final _isLoggedIn = const LoginRepository().isLoggedIn();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isLoggedIn,
      builder: (context, snapshot) {
        final loggedIn = snapshot.data;
        if (loggedIn == null) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (loggedIn) return const DashboardScreen();

        return LoginScreen(
          logoAsset: 'assets/images/logo.png',
          version: '1.0.1',
          releaseDate: '12/24/2026',
          onLoginSuccess: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const DashboardScreen()),
            );
          },
        );
      },
    );
  }
}