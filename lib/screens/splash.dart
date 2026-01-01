import 'package:flutter/material.dart';
import '../services/auth_storage.dart';
import '../services/erpnext_api.dart';
import 'login.dart';
import 'home.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Small delay for splash effect
    await Future.delayed(const Duration(milliseconds: 500));

    // Get saved session
    final session = await AuthStorage.getActiveSession();

    if (session == null) {
      // No saved session, go to login
      _goToLogin();
      return;
    }

    final site = session['site'] as String?;
    final cookie = session['cookie'] as String?;

    if (site == null || cookie == null || site.isEmpty || cookie.isEmpty) {
      _goToLogin();
      return;
    }

    // Verify token is still valid
    try {
      final user = await ErpNextApi.getLoggedUser(site, cookie);

      if (user != null && user.isNotEmpty) {
        // Token is valid, go to home
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(
              user: user,
              site: site,
              cookie: cookie,
            ),
          ),
        );
      } else {
        // Token invalid
        await AuthStorage.clearActiveSession();
        _goToLogin();
      }
    } catch (e) {
      // Error checking token, go to login
      await AuthStorage.clearActiveSession();
      _goToLogin();
    }
  }

  void _goToLogin() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade400,
              Colors.blue.shade700,
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                Icons.business_center,
                color: Colors.blue.shade700,
                size: 50,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'HRMS',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 48),
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

