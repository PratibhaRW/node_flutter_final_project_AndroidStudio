import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🔹 ADDED

// Local imports
import 'adminportal.dart';
import 'models/grievance_model.dart';
import 'services/api_service.dart';

/// =====================
///  SharedPreferences helpers for Citizen auth
/// =====================
const String _citizenEmailsKey = 'citizen_emails';

Future<void> _saveCitizenRegistration({
  required String email,
  required String password,
  required String fullName,
}) async {
  final prefs = await SharedPreferences.getInstance();

  // Maintain list of registered emails
  final emails = prefs.getStringList(_citizenEmailsKey) ?? [];
  if (!emails.contains(email)) {
    emails.add(email);
    await prefs.setStringList(_citizenEmailsKey, emails);
  }

  // Store password and optional full name
  await prefs.setString('citizen_password_$email', password);
  await prefs.setString('citizen_fullname_$email', fullName);
}

Future<bool> _isCitizenRegistered(String email) async {
  final prefs = await SharedPreferences.getInstance();
  final emails = prefs.getStringList(_citizenEmailsKey) ?? [];
  return emails.contains(email);
}

Future<String?> _getCitizenPassword(String email) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('citizen_password_$email');
}

/// Global helpline launcher (1902)
Future<void> launchHelpline() async {
  final Uri uri = Uri(scheme: "tel", path: "1902");
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else {
    // Fallback for web / simulator
    // ignore: avoid_print
    print('Could not launch $uri');
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GrievanceApp());
}

/// Alias used by some test templates
class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => const GrievanceApp();
}

class GrievanceApp extends StatelessWidget {
  const GrievanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Karnataka Quick Redressal System',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        colorScheme: ColorScheme.fromSwatch().copyWith(
          secondary: const Color(0xFF00C853),
          primary: const Color(0xFF1976D2),
        ),
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// ======================================================
//  Splash Screen
// ======================================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToLogin();
  }

  Future<void> _navigateToLogin() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginWrapperPage(),
      ),
    );
  }

  Widget _buildLogo(double size) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Image.asset(
          'assets/logo.png',
          height: size,
          width: size,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: size,
              height: size,
              color: Colors.white,
              child: Icon(
                Icons.shield_outlined,
                size: size * 0.6,
                color: Colors.blue,
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1976D2),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLogo(120),
            const SizedBox(height: 20),
            const Text(
              "Karnataka Quick Redressal App",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              "A Karnataka Government Initiative",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
//  Login Wrapper  (Citizen | Admin)
// ======================================================

class LoginWrapperPage extends StatefulWidget {
  const LoginWrapperPage({super.key});

  @override
  State<LoginWrapperPage> createState() => _LoginWrapperPageState();
}

class _LoginWrapperPageState extends State<LoginWrapperPage> {
  bool isCitizen = true;

  // Will hold name returned from RegistrationPage
  String? _registeredUserName;

  Widget _buildLogo(double size) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Image.asset(
          'assets/logo.png',
          height: size,
          width: size,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: size,
              width: size,
              color: Colors.blue.shade100,
              child: Icon(
                Icons.shield_outlined,
                size: size * 0.6,
                color: Colors.blue,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildToggleChip(
      BuildContext context,
      IconData icon,
      String text,
      bool isCitizenPortal,
      ) {
    return GestureDetector(
      onTap: () => setState(() => isCitizen = isCitizenPortal),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isCitizen == isCitizenPortal
              ? Colors.blue.withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isCitizen == isCitizenPortal
                ? Colors.blue
                : Colors.grey.withOpacity(0.4),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isCitizen == isCitizenPortal ? Colors.blue : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                color:
                isCitizen == isCitizenPortal ? Colors.blue : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginCard(BuildContext context) {
    if (isCitizen) {
      return CitizenLoginPage(
        onRegisterTap: () async {
          final registeredName = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RegistrationPage(),
            ),
          );
          if (registeredName != null && registeredName is String) {
            setState(() => _registeredUserName = registeredName);
          }
        },
        initialUserName: _registeredUserName,
      );
    } else {
      // Admin side login from adminportal.dart
      return const AdminLoginPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLogo(40),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Karnataka Quick Redressal System",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Secure Access Portal",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildToggleChip(
                      context, Icons.person, "Citizen Portal", true),
                  const SizedBox(width: 20),
                  _buildToggleChip(
                      context, Icons.security, "Admin Portal", false),
                ],
              ),
              const SizedBox(height: 20),
              _buildLoginCard(context),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================
//  Citizen Login + Registration (with SharedPreferences auth)
// ======================================================

class CitizenLoginPage extends StatefulWidget {
  final VoidCallback onRegisterTap;
  final String? initialUserName;

  const CitizenLoginPage({
    required this.onRegisterTap,
    this.initialUserName,
    super.key,
  });

  @override
  State<CitizenLoginPage> createState() => _CitizenLoginPageState();
}

class _CitizenLoginPageState extends State<CitizenLoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  // 🔹 UPDATED: Now checks email + password from SharedPreferences
  void _submitLogin() async {
    if (_formKey.currentState!.validate()) {
      final email = emailCtrl.text.trim().toLowerCase();
      final password = passCtrl.text;

      // 1. Check if email is registered
      final isRegistered = await _isCitizenRegistered(email);
      if (!isRegistered) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No account found for this email. Please register first.',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // 2. Check password
      final storedPassword = await _getCitizenPassword(email);
      if (storedPassword == null || storedPassword != password) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Incorrect password. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // 3. If both correct → proceed to home
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logging in as $email ...')),
      );

      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;

        // ✅ Always use email as user key
        final userKey = email;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomePage(userName: userKey),
          ),
        );
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid credentials in all fields.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildLoginField(
      String label,
      String hint,
      IconData icon, {
        bool obscureText = false,
        bool showEye = false,
        TextEditingController? controller,
        String? Function(String?)? validator,
        VoidCallback? onEyeTap,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white, fontSize: 14)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            prefixIcon: Icon(icon, color: Colors.grey),
            suffixIcon: showEye
                ? IconButton(
              icon: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.grey,
              ),
              onPressed: onEyeTap,
            )
                : null,
            contentPadding:
            const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          ),
          keyboardType: label.contains('Email')
              ? TextInputType.emailAddress
              : TextInputType.text,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).colorScheme.secondary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Form(
          key: _formKey,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Citizen Login",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Access your grievance dashboard",
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 18),
                _buildLoginField(
                  "Email Address",
                  "Enter your email",
                  Icons.email,
                  controller: emailCtrl,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Email is required';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildLoginField(
                  "Password",
                  "Enter your password",
                  Icons.lock,
                  obscureText: _obscurePassword,
                  showEye: true,
                  controller: passCtrl,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password is required';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                  onEyeTap: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Theme.of(context).primaryColor,
                      padding:
                      const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Sign In",
                        style: TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: widget.onRegisterTap,
                    child: const Text(
                      "Don't have an account? Register here...",
                      style: TextStyle(
                        color: Colors.white,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ]),
        ),
      ),
    );
  }
}

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final TextEditingController fullNameCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController phoneCtrl = TextEditingController();
  final TextEditingController aadhaarCtrl = TextEditingController();
  final TextEditingController passwordCtrl = TextEditingController();
  String? selectedDistrict;

  @override
  void dispose() {
    fullNameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    aadhaarCtrl.dispose();
    passwordCtrl.dispose();
    super.dispose();
  }

  Widget _buildRegistrationField(
      String label,
      String hint,
      IconData icon, {
        bool obscureText = false,
        bool isDropdown = false,
        TextEditingController? controller,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white, fontSize: 14)),
        const SizedBox(height: 8),
        if (isDropdown)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                border: InputBorder.none,
              ),
              value: selectedDistrict,
              items: const [
                "Bengaluru Urban",
                "Mysuru",
                "Mangaluru",
              ]
                  .map((e) =>
                  DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (value) =>
                  setState(() => selectedDistrict = value),
            ),
          )
        else
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              prefixIcon: Icon(icon, color: Colors.grey),
            ),
            obscureText: obscureText,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("New Registration"),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF1976D2),
                      Color(0xFF00C853),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "New Registration",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Create your citizen account",
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 24),
                    _buildRegistrationField(
                      "Full Name",
                      "Enter your full name",
                      Icons.person_outline,
                      controller: fullNameCtrl,
                    ),
                    const SizedBox(height: 16),
                    _buildRegistrationField(
                      "Email Address",
                      "Enter your email",
                      Icons.email_outlined,
                      controller: emailCtrl,
                    ),
                    const SizedBox(height: 16),
                    _buildRegistrationField(
                      "Phone Number",
                      "+91 XXXXX XXXXX",
                      Icons.phone_outlined,
                      controller: phoneCtrl,
                    ),
                    const SizedBox(height: 16),
                    _buildRegistrationField(
                      "Aadhaar Number",
                      "XXXX XXXX XXXX",
                      Icons.credit_card_outlined,
                      controller: aadhaarCtrl,
                    ),
                    const SizedBox(height: 16),
                    _buildRegistrationField(
                      "District",
                      "Select your district",
                      Icons.location_on_outlined,
                      isDropdown: true,
                    ),
                    const SizedBox(height: 16),
                    _buildRegistrationField(
                      "Password",
                      "Create a strong password",
                      Icons.lock_outlined,
                      obscureText: true,
                      controller: passwordCtrl,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        // 🔹 UPDATED: save to SharedPreferences
                        onPressed: () async {
                          final fullName = fullNameCtrl.text.trim();
                          final email =
                          emailCtrl.text.trim().toLowerCase();
                          final password =
                          passwordCtrl.text.trim();

                          if (fullName.isEmpty ||
                              email.isEmpty ||
                              password.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Please enter full name, email and password.'),
                              ),
                            );
                            return;
                          }

                          // Save registration details
                          await _saveCitizenRegistration(
                            email: email,
                            password: password,
                            fullName: fullName,
                          );

                          // We will use EMAIL as the stable user key.
                          final newUserKey = email;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Registration Successful for $fullName! Please Log In with $email.",
                              ),
                              duration:
                              const Duration(seconds: 3),
                            ),
                          );

                          // Return the email as the "userName"/key.
                          Navigator.pop(context, newUserKey);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor:
                          Theme.of(context).primaryColor,
                          padding: const EdgeInsets.symmetric(
                              vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "Create Account",
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blue.withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  const Icon(Icons.shield_outlined,
                      color: Colors.blue),
                  const SizedBox(height: 8),
                  const Text(
                    "Your Privacy is Protected",
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "All data is used only for grievance resolution as per government standards.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
//  Citizen Home Dashboard
// ======================================================

class HomePage extends StatefulWidget {
  final String userName;
  const HomePage({required this.userName, super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loading = false;
  String? _error;
  List<GrievanceModel> _myGrievances = [];

  int get totalGrievances => _myGrievances.length;
  int get pending =>
      _myGrievances.where((g) => (g.status ?? '') == 'New').length;
  int get resolved =>
      _myGrievances.where((g) => (g.status ?? '') == 'Resolved').length;
  int get inProgress => _myGrievances
      .where((g) => (g.status ?? '') == 'In Progress')
      .length;

  @override
  void initState() {
    super.initState();
    _loadMyGrievances();
  }

  Future<void> _loadMyGrievances() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final all = await ApiService.fetchAllGrievances();
      final mine =
      all.where((g) => g.userName == widget.userName).toList();
      mine.sort((a, b) {
        final ad =
            a.dateSubmitted ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bd =
            b.dateSubmitted ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bd.compareTo(ad);
      });
      setState(() => _myGrievances = mine);
    } catch (e) {
      setState(() => _error = 'Failed to load grievances: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<GrievanceModel> get _recentGrievances =>
      _myGrievances.length <= 3
          ? _myGrievances
          : _myGrievances.take(3).toList();

  Widget _buildDashboardCard(
      String title,
      int count,
      IconData icon,
      Color color, {
        VoidCallback? onTap,
      }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                  Icon(icon, color: color, size: 24),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(
      String title,
      IconData icon,
      VoidCallback onTap, {
        Color color = Colors.black,
        Color textColor = Colors.white,
      }) {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, color: textColor),
          label: Text(title, style: TextStyle(color: textColor)),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: textColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(
                vertical: 16, horizontal: 12),
            side: color == Colors.white
                ? const BorderSide(color: Colors.blue, width: 1.5)
                : null,
            elevation: color == Colors.white ? 2 : 4,
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(
      String title, String subtitle, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openGrievanceForm() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            GrievanceForm(userName: widget.userName),
      ),
    );
    if (result != null) {
      // A grievance was created; reload
      _loadMyGrievances();
    }
  }

  Future<void> _openTrackStatus({String? statusFilter}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CitizenGrievanceListScreen(
          userName: widget.userName,
          statusFilter: statusFilter,
        ),
      ),
    );
    _loadMyGrievances();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Grievance Management System"),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            DrawerHeader(
              decoration:
              BoxDecoration(color: Theme.of(context).primaryColor),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person,
                        color: Colors.blue, size: 30),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    "Citizen",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Dashboard'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Submit Grievance'),
              onTap: () {
                Navigator.pop(context);
                _openGrievanceForm();
              },
            ),
            ListTile(
              leading: const Icon(Icons.track_changes_outlined),
              title: const Text('Track Status'),
              onTap: () {
                Navigator.pop(context);
                _openTrackStatus();
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Help & Chatbot'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => HelpFAQPage(),
                  ),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.call, color: Colors.red),
              title: const Text('Emergency Helpline 1902'),
              onTap: launchHelpline,
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              onTap: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                      builder: (context) =>
                      const LoginWrapperPage()),
                      (Route<dynamic> route) => false,
                );
              },
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _error!,
            style: const TextStyle(
                color: Colors.red, fontSize: 16),
          ),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor,
                    Theme.of(context)
                        .colorScheme
                        .secondary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius:
                BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Welcome back, ${widget.userName}!",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Track your grievances and stay updated on their progress.",
                          style: TextStyle(
                              color:
                              Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding:
                        const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white
                              .withOpacity(0.2),
                          borderRadius:
                          BorderRadius.circular(
                              8),
                        ),
                        child: Text(
                          "Today\n${DateTime.now().day} ${[
                            'Jan',
                            'Feb',
                            'Mar',
                            'Apr',
                            'May',
                            'Jun',
                            'Jul',
                            'Aug',
                            'Sep',
                            'Oct',
                            'Nov',
                            'Dec'
                          ][DateTime.now().month - 1]}",
                          textAlign:
                          TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Icon(
                        Icons.person_outline,
                        color: Colors.white,
                        size: 28,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                _buildDashboardCard(
                  'Total Grievances',
                  totalGrievances,
                  Icons.file_copy_outlined,
                  Colors.blue,
                  onTap: () =>
                      _openTrackStatus(
                          statusFilter: null),
                ),
                const SizedBox(width: 16),
                _buildDashboardCard(
                  'Pending',
                  pending,
                  Icons
                      .pending_actions_outlined,
                  Colors.orange,
                  onTap: () =>
                      _openTrackStatus(
                          statusFilter:
                          'New'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildDashboardCard(
                  'Resolved',
                  resolved,
                  Icons.check_circle_outline,
                  Colors.green,
                  onTap: () => _openTrackStatus(
                      statusFilter:
                      'Resolved'),
                ),
                const SizedBox(width: 16),
                _buildDashboardCard(
                  'In Progress',
                  inProgress,
                  Icons.directions_run_outlined,
                  Colors.purple,
                  onTap: () => _openTrackStatus(
                      statusFilter:
                      'In Progress'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              "Recent Grievances",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            if (_recentGrievances.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius:
                  BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.grey
                        .withOpacity(0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.grey,
                        size: 40),
                    const SizedBox(height: 8),
                    Text(
                      "No grievances submitted yet.",
                      style: TextStyle(
                          color:
                          Colors.grey[600]),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: _recentGrievances
                    .map(
                      (g) => Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.assignment,
                        color: getStatusColor(
                            g.status),
                      ),
                      title: Text(
                          '${g.id ?? '-'} • ${g.title}'),
                      subtitle: Text(
                        '${g.status ?? ''} • '
                            '${g.dateSubmitted?.day ?? '-'} / '
                            '${g.dateSubmitted?.month ?? '-'} / '
                            '${g.dateSubmitted?.year ?? '-'}',
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                CitizenGrievanceDetailScreen(
                                  grievance:
                                  g,
                                ),
                          ),
                        );
                      },
                    ),
                  ),
                )
                    .toList(),
              ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Quick Actions",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight:
                          FontWeight.bold,
                          color: Colors
                              .grey[800],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildQuickActionButton(
                        'Submit New Grievance',
                        Icons
                            .add_circle_outline,
                        _openGrievanceForm,
                        color: Theme.of(
                            context)
                            .primaryColor,
                      ),
                      _buildQuickActionButton(
                        'Chat with AI Assistant',
                        Icons.chat_outlined,
                            () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) =>
                                HelpFAQPage(),
                          ),
                        ),
                        color: Colors.white,
                        textColor:
                        Theme.of(context)
                            .primaryColor,
                      ),
                      _buildQuickActionButton(
                        'Call 1902 Helpline',
                        Icons.call_outlined,
                        launchHelpline,
                        color: Colors.red,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Advanced Features",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight:
                          FontWeight.bold,
                          color: Colors
                              .grey[800],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildFeatureCard(
                        'Voice Input',
                        'Speak in Kannada/English',
                        Icons.mic_none,
                      ),
                      const SizedBox(height: 8),
                      _buildFeatureCard(
                        'Photo Upload',
                        'Add visual evidence',
                        Icons
                            .photo_camera_outlined,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue
                    .withOpacity(0.1),
                borderRadius:
                BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blue
                      .withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  const Text(
                    "Need Help?",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight:
                      FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Our AI assistant is available 24/7 to help you with your grievance and answer FAQs.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                HelpFAQPage(),
                          ),
                        ),
                    icon: const Icon(
                        Icons.chat_bubble_outline),
                    label: const Text("Start Chat"),
                    style:
                    ElevatedButton.styleFrom(
                      backgroundColor:
                      Colors.blue,
                      foregroundColor:
                      Colors.white,
                      shape:
                      RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius
                            .circular(20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
//  Citizen Track Status List + Detail (READ-ONLY)
// ======================================================

class CitizenGrievanceListScreen extends StatefulWidget {
  final String userName;
  final String? statusFilter;

  const CitizenGrievanceListScreen({
    super.key,
    required this.userName,
    this.statusFilter,
  });

  @override
  State<CitizenGrievanceListScreen> createState() =>
      _CitizenGrievanceListScreenState();
}

class _CitizenGrievanceListScreenState
    extends State<CitizenGrievanceListScreen> {
  bool _loading = false;
  String? _error;
  List<GrievanceModel> _list = [];

  String _search = '';
  String _selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    if (widget.statusFilter != null) {
      _selectedStatus = widget.statusFilter!;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final all = await ApiService.fetchAllGrievances();
      final mine =
      all.where((g) => g.userName == widget.userName).toList();
      mine.sort((a, b) {
        final ad =
            a.dateSubmitted ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bd =
            b.dateSubmitted ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bd.compareTo(ad);
      });
      setState(() => _list = mine);
    } catch (e) {
      setState(() => _error = 'Failed to load grievances: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<GrievanceModel> get filtered {
    return _list.where((g) {
      final matchesStatus = _selectedStatus == 'All' ||
          (g.status ?? '') == _selectedStatus;
      final q = _search.toLowerCase();
      final matchesSearch = _search.isEmpty ||
          (g.id ?? '').toLowerCase().contains(q) ||
          g.title.toLowerCase().contains(q);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Grievances'),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Text(
          _error!,
          style: const TextStyle(color: Colors.red),
        ),
      )
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration:
                    const InputDecoration(
                      prefixIcon:
                      Icon(Icons.search),
                      hintText:
                      'Search by id or title',
                    ),
                    onChanged: (v) =>
                        setState(() => _search = v),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedStatus,
                  items: const [
                    'All',
                    'New',
                    'In Progress',
                    'Awaiting User Reply',
                    'On Hold',
                    'Resolved',
                    'Closed (No Action)',
                  ]
                      .map(
                        (s) => DropdownMenuItem(
                      value: s,
                      child: Text(s),
                    ),
                  )
                      .toList(),
                  onChanged: (v) => setState(
                          () => _selectedStatus = v!),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
              child:
              Text('No grievances found.'),
            )
                : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (c, i) {
                final g = filtered[i];
                return Card(
                  margin:
                  const EdgeInsets
                      .symmetric(
                      horizontal: 8,
                      vertical: 5),
                  child: ListTile(
                    leading: Icon(
                      Icons.assignment,
                      color: getStatusColor(
                          g.status),
                    ),
                    title: Text(
                        '${g.id ?? '-'} • ${g.title}'),
                    subtitle: Text(
                      '${g.status ?? ''} • '
                          '${g.dateSubmitted?.day ?? '-'} / '
                          '${g.dateSubmitted?.month ?? '-'} / '
                          '${g.dateSubmitted?.year ?? '-'}',
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CitizenGrievanceDetailScreen(
                                grievance:
                                g,
                              ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class CitizenGrievanceDetailScreen extends StatelessWidget {
  final GrievanceModel grievance;

  const CitizenGrievanceDetailScreen(
      {super.key, required this.grievance});

  @override
  Widget build(BuildContext context) {
    final g = grievance;
    return Scaffold(
      appBar: AppBar(
        title: Text(g.id ?? 'Grievance Details'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Chip(
                      label: Text(g.status ?? 'Unknown'),
                      backgroundColor:
                      getStatusColor(g.status)
                          .withOpacity(0.15),
                      labelStyle: TextStyle(
                        color: getStatusColor(g.status),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Submitted by: ${g.userName} • '
                          '${g.dateSubmitted?.day ?? '-'} / '
                          '${g.dateSubmitted?.month ?? '-'} / '
                          '${g.dateSubmitted?.year ?? '-'}',
                    ),
                    if ((g.address ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Address: ${g.address}'),
                    ],
                    const SizedBox(height: 8),
                    const Text(
                      'Description:',
                      style:
                      TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(g.description),
                    const SizedBox(height: 8),
                    const Text(
                      'Admin Remark:',
                      style:
                      TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      (g.adminResolutionRemark ?? '').isEmpty
                          ? 'No remark yet.'
                          : g.adminResolutionRemark!,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (g.imageUrls.isNotEmpty) ...[
              const Text(
                'Attached Images',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics:
                const NeverScrollableScrollPhysics(),
                itemCount: g.imageUrls.length,
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                ),
                itemBuilder: (context, index) {
                  final imgUrl =
                  ApiService.buildImageUrl(
                      g.imageUrls[index]);
                  return ClipRRect(
                    borderRadius:
                    BorderRadius.circular(8),
                    child: Image.network(
                      imgUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error,
                          stackTrace) =>
                      const Center(
                          child: Icon(
                              Icons.broken_image)),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Note: This is a read-only view. You cannot modify submitted grievance details.',
              style:
              TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
//  GrievanceForm – submits to Node backend via ApiService
// ======================================================

class GrievanceForm extends StatefulWidget {
  final String userName;
  const GrievanceForm({required this.userName, super.key});

  @override
  State<GrievanceForm> createState() => _GrievanceFormState();
}

class _GrievanceFormState extends State<GrievanceForm> {
  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController _addressCtrl =
  TextEditingController();
  final ImagePicker _picker = ImagePicker();

  final List<Uint8List?> images = [null, null, null];

  late stt.SpeechToText _speech;
  bool isListening = false;
  bool showTick = false;
  bool showCross = false;

  bool _gettingLocation = false;
  Position? _currentPosition;
  String? _currentAddress;
  bool _manualAddressMode = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  @override
  void dispose() {
    descCtrl.dispose();
    _addressCtrl.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _pickImage(int index, bool fromCamera) async {
    try {
      final pickedFile = await _picker.pickImage(
        source:
        fromCamera ? ImageSource.camera : ImageSource.gallery,
      );
      if (pickedFile == null) return;

      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        setState(() => images[index] = bytes);
      } else {
        final file = File(pickedFile.path);
        final String targetPath =
            "${file.parent.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg";

        final XFile? compressedFile =
        await FlutterImageCompress.compressAndGetFile(
          file.absolute.path,
          targetPath,
          quality: 72,
          format: CompressFormat.jpeg,
        );

        if (compressedFile != null) {
          final bytes = await compressedFile.readAsBytes();
          setState(() => images[index] = bytes);
        } else {
          final bytes = await file.readAsBytes();
          setState(() => images[index] = bytes);
        }
      }
    } catch (e, st) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Image error: $e')),
        );
      }
      // ignore: avoid_print
      print('Image pick error: $e\n$st');
    }
  }

  void _removeImage(int index) =>
      setState(() => images[index] = null);

  // Speech input
  Future<void> _startListening() async {
    try {
      bool available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'notListening') {
            setState(() {
              isListening = false;
              showTick = true;
              showCross = true;
            });
          }
        },
        onError: (error) {
          setState(() => isListening = false);
        },
      );
      if (!available) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
              Text('Speech recognition not available.'),
            ),
          );
        }
        return;
      }
      setState(() {
        isListening = true;
        showTick = false;
        showCross = false;
      });
      _speech.listen(
        onResult: (result) {
          setState(() {
            descCtrl.text = result.recognizedWords;
            descCtrl.selection =
                TextSelection.fromPosition(
                  TextPosition(offset: descCtrl.text.length),
                );
          });
        },
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Speech init error: $e')),
        );
      }
    }
  }

  void _stopListening() {
    setState(() {
      isListening = false;
      showTick = true;
      showCross = true;
    });
    _speech.stop();
  }

  void _confirmText() {
    setState(() {
      showTick = false;
      showCross = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voice input confirmed!')),
      );
    }
  }

  void _clearTextAndRestart() {
    setState(() {
      descCtrl.clear();
      showTick = false;
      showCross = false;
    });
    _startListening();
  }

  Future<bool> _ensureLocationServiceAndPermission() async {
    if (kIsWeb) return true;
    bool serviceEnabled =
    await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location services are disabled. Please enable location.',
            ),
          ),
        );
      }
      return false;
    }
    LocationPermission permission =
    await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Location permission denied')),
          );
        }
        return false;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location permission permanently denied. Enable from settings.',
            ),
          ),
        );
      }
      return false;
    }
    return true;
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _gettingLocation = true;
      _manualAddressMode = false;
    });
    final ok = await _ensureLocationServiceAndPermission();
    if (!ok) {
      setState(() => _gettingLocation = false);
      return;
    }
    try {
      Position? last;
      if (!kIsWeb)
        last = await Geolocator.getLastKnownPosition();
      Position position;
      if (last != null) {
        final lastTs = last.timestamp;
        if (lastTs != null &&
            DateTime.now()
                .difference(lastTs)
                .inMinutes <=
                2) {
          position = last;
        } else {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
            timeLimit: const Duration(seconds: 10),
          );
        }
      } else {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 10),
        );
      }
      setState(() => _currentPosition = position);

      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = [
            if ((p.name ?? '').isNotEmpty) p.name,
            if ((p.subLocality ?? '').isNotEmpty)
              p.subLocality,
            if ((p.locality ?? '').isNotEmpty)
              p.locality,
            if ((p.subAdministrativeArea ?? '')
                .isNotEmpty)
              p.subAdministrativeArea,
            if ((p.administrativeArea ?? '')
                .isNotEmpty)
              p.administrativeArea,
            if ((p.postalCode ?? '').isNotEmpty)
              p.postalCode,
            if ((p.country ?? '').isNotEmpty)
              p.country,
          ];
          final addr = parts
              .where((s) => s != null && s.isNotEmpty)
              .join(', ');
          setState(() {
            _currentAddress = addr;
            _addressCtrl.text = addr;
          });
        }
      } catch (_) {
        // ignore geocoding errors
      }
    } on TimeoutException catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
              Text('Location request timed out.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
              Text('Unable to get location: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  Widget _buildImagePicker(int index) {
    final hasImage = images[index] != null;
    final imageBytes = images[index];
    return GestureDetector(
      onTap: () {
        if (hasImage) return;
        showModalBottomSheet(
          context: context,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                  top: Radius.circular(25.0))),
          builder: (c) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add Supporting Evidence',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                        Icons.photo_library,
                        color: Colors.blue),
                    title: const Text('Upload from Gallery'),
                    onTap: () {
                      Navigator.pop(c);
                      _pickImage(index, false);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.camera_alt,
                        color: Colors.green),
                    title: const Text('Take a Photo'),
                    onTap: () {
                      Navigator.pop(c);
                      _pickImage(index, true);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: hasImage
              ? Colors.grey.shade100
              : Colors.blue.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasImage
                ? Colors.grey.shade300
                : Colors.blue.shade200,
            width: 2,
          ),
          boxShadow: hasImage
              ? [
            BoxShadow(
              color: Colors.black
                  .withOpacity(0.1),
              blurRadius: 5,
            )
          ]
              : null,
        ),
        child: hasImage
            ? Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius:
              BorderRadius.circular(10),
              child: Image.memory(imageBytes!,
                  fit: BoxFit.cover),
            ),
            Positioned(
              right: -5,
              top: -5,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white,
                      width: 1),
                ),
                child: IconButton(
                  icon: const Icon(Icons.close,
                      color: Colors.white,
                      size: 15),
                  padding: EdgeInsets.zero,
                  constraints:
                  const BoxConstraints(),
                  onPressed: () =>
                      _removeImage(index),
                ),
              ),
            ),
          ],
        )
            : const Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo,
                color: Colors.blue, size: 30),
            SizedBox(height: 6),
            Text(
              'Add Photo',
              style: TextStyle(
                  color: Colors.blue,
                  fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitGrievance() async {
    if (descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please describe your grievance before submitting.'),
        ),
      );
      return;
    }
    final manualAddr = _addressCtrl.text.trim();
    if (!_manualAddressMode &&
        _currentPosition == null &&
        manualAddr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please capture your location using "Get Location" or type address manually before submitting.',
          ),
        ),
      );
      return;
    }

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
      const Center(child: CircularProgressIndicator()),
    );

    try {
      String title = descCtrl.text.trim().split('\n').first;
      if (title.length > 80) {
        title = title.substring(0, 80);
      }

      final grievance = GrievanceModel(
        userName: widget.userName,
        title: title,
        description: descCtrl.text.trim(),
        address: manualAddr.isNotEmpty
            ? manualAddr
            : (_currentAddress ?? ''),
        latitude: _currentPosition?.latitude,
        longitude: _currentPosition?.longitude,
      );

      final List<Uint8List> imageBytes =
      images.whereType<Uint8List>().toList();

      final created = await ApiService.createGrievance(
          grievance, imageBytes);

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true)
          .pop(); // close loading

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Your grievance has been submitted successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      // Return created grievance to previous screen (so it can refresh)
      Navigator.pop(context, created);
    } catch (e, st) {
      try {
        Navigator.of(context, rootNavigator: true)
            .pop();
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Failed to submit grievance: $e')),
        );
      }
      // ignore: avoid_print
      print('Grievance submit error: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit New Grievance'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Text(
              'Grievance Details',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Provide a detailed description of the issue you are facing.',
              style:
              TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const Divider(height: 30),
            Text(
              '1. Description (Required)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              maxLines: 6,
              decoration: InputDecoration(
                labelText:
                'Describe your grievance here...',
                alignLabelWithHint: true,
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color:
                    Theme.of(context).primaryColor,
                    width: 2,
                  ),
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(
                      bottom: 80.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment:
                    MainAxisAlignment.end,
                    children: [
                      if (isListening)
                        Padding(
                          padding:
                          const EdgeInsets.only(
                              right: 8.0),
                          child: IconButton(
                            icon: const Icon(Icons.mic,
                                color: Colors.red,
                                size: 30),
                            onPressed: _stopListening,
                            tooltip:
                            'Tap to stop recording',
                          ),
                        ),
                      if (showTick)
                        IconButton(
                          icon: const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 30),
                          onPressed: _confirmText,
                          tooltip: 'Confirm text',
                        ),
                      if (showCross)
                        IconButton(
                          icon: const Icon(Icons.cancel,
                              color: Colors.red,
                              size: 30),
                          onPressed:
                          _clearTextAndRestart,
                          tooltip:
                          'Clear and restart voice input',
                        ),
                      if (!isListening &&
                          !showTick &&
                          !showCross)
                        IconButton(
                          icon: const Icon(
                              Icons.mic_none,
                              size: 30,
                              color:
                              Colors.blueGrey),
                          onPressed: _startListening,
                          tooltip:
                          'Tap to start voice input (Kannada/English)',
                        ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '2. Location (Required)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding:
                const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _manualAddressMode
                              ? TextField(
                            controller:
                            _addressCtrl,
                            decoration:
                            const InputDecoration(
                              labelText:
                              'Enter address (manually)',
                              border:
                              OutlineInputBorder(),
                            ),
                          )
                              : (_currentAddress != null
                              ? Text(
                              'Address: $_currentAddress')
                              : _currentPosition !=
                              null
                              ? Text(
                              'Lat: ${_currentPosition!.latitude.toStringAsFixed(6)}, '
                                  'Lng: ${_currentPosition!.longitude.toStringAsFixed(6)}')
                              : const Text(
                              'No location captured yet.')),
                        ),
                        const SizedBox(width: 8),
                        _gettingLocation
                            ? const SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child:
                            CircularProgressIndicator(),
                          ),
                        )
                            : Column(
                          children: [
                            ElevatedButton.icon(
                              onPressed:
                              _getCurrentLocation,
                              icon: const Icon(
                                  Icons
                                      .my_location),
                              label: const Text(
                                  'Get Location'),
                            ),
                            const SizedBox(
                                height: 6),
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _manualAddressMode =
                                  !_manualAddressMode;
                                  if (!_manualAddressMode &&
                                      _currentAddress !=
                                          null) {
                                    _addressCtrl
                                        .text =
                                    _currentAddress!;
                                  }
                                });
                              },
                              icon: Icon(
                                  _manualAddressMode
                                      ? Icons
                                      .location_on_outlined
                                      : Icons
                                      .edit_location),
                              label: Text(
                                _manualAddressMode
                                    ? 'Use GPS'
                                    : 'Type address',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Press "Get Location" to auto-fill your location, or choose "Type address" to enter manually.',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '3. Attach Evidence (Optional, Max 3)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                for (int i = 0; i < 3; i++)
                  _buildImagePicker(i)
              ],
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitGrievance,
                icon: const Icon(Icons.send,
                    color: Colors.white),
                label: const Text(
                  'SUBMIT GRIEVANCE',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(
                      vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(12),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ======================================================
//  Help & FAQ (AI Chatbot) – same logic, only UI
// ======================================================

class HelpFAQPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Assistant & Help Center"),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: ChatbotView(),
    );
  }
}

class ChatbotView extends StatefulWidget {
  @override
  State<ChatbotView> createState() => _ChatbotViewState();
}

class _ChatbotViewState extends State<ChatbotView> {
  final TextEditingController _textController =
  TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _messages = [];
  String _currentStep = 'greeting';

  final Map<String, List<String>> _stepOptions = {
    'greeting': [
      '1. Getting Started',
      '2. Tracking',
      '3. Categories',
      '4. Support'
    ],
    '1. Getting Started': [
      'How do I submit a new grievance?',
      'What documents do I need?',
      'How long does resolution take?',
      'Can I submit anonymously?'
    ],
    '2. Tracking': [
      'How to track my grievance status?',
      'What do different statuses mean?',
      'When will I get updates?',
      'Can I modify my complaint?'
    ],
    '3. Categories': [
      'What types of grievances can I submit?',
      'Which department handles water issues?',
      'How to report road problems?',
      'Emergency complaint procedure?'
    ],
    '4. Support': [
      'How to contact someone?',
      'What if my issue is not resolved?',
      'Grievance-based feedback',
      'How to provide feedback?'
    ],
    'follow_up': ['Yes', 'No'],
  };

  final Color _aiQuestionColor = Colors.lightBlue.shade50;
  final Color _yesButtonColor = Colors.lightGreen.shade400;
  final Color _noButtonColor = Colors.red.shade400;

  @override
  void initState() {
    super.initState();
    _startNewConversation();
  }

  void _startNewConversation() {
    _messages.clear();
    _currentStep = 'greeting';
    _addAiMessage(
      _getAiResponse('greeting'),
      options: _stepOptions['greeting'],
    );
  }

  void _addAiMessage(String text, {List<String>? options}) {
    if (!mounted) return;
    setState(() {
      _messages.add({
        'type': 'ai',
        'text': text,
        'options': options,
      });
    });
    Future.delayed(const Duration(milliseconds: 50), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _addUserMessage(String text) {
    if (!mounted) return;
    setState(() {
      _messages.add({'type': 'user', 'text': text});
    });
    _handleUserInteraction(text);
  }

  String _getAiResponse(String step) {
    switch (step) {
      case 'greeting':
        return "Hello! I'm your AI assistant for Karnataka Quick Redressal. Please select a topic you need help with:";
      case '1. Getting Started':
      case '2. Tracking':
      case '3. Categories':
      case '4. Support':
        return "You have selected: **${step.split('. ').last}**. Choose a question below to get a detailed answer:";
      case 'How do I submit a new grievance?':
        return "Go to Dashboard → Submit Grievance. Fill issue details, attach photos or voice input, and submit. You’ll get a GRV ID.";
      case 'What documents do I need?':
        return "Usually just your Aadhaar, contact details, and any supporting evidence (photos, bills, etc.).";
      case 'How long does resolution take?':
        return "Minor issues: 7–15 days. Complex cases may take longer depending on department workload.";
      case 'Can I submit anonymously?':
        return "No, basic identification is needed to ensure accountability and proper follow-up.";
      case 'How to track my grievance status?':
        return "Use the Track Status menu. Enter your GRV ID or check your list of submitted grievances in the app.";
      case 'What do different statuses mean?':
        return "New = received; In Progress = assigned and being worked on; Resolved = action taken; On Hold / Awaiting User Reply = waiting for more info.";
      case 'When will I get updates?':
        return "Whenever the status changes, you’ll see updates inside the app under Track Status.";
      case 'Can I modify my complaint?':
        return "After submission you generally cannot edit text, but you may add extra information by contacting support.";
      case 'What types of grievances can I submit?':
        return "Roads, streetlights, water supply, drainage, waste, health, education, and many other civic issues.";
      case 'Which department handles water issues?':
        return "Usually the local water board / municipal water department. The admin portal assigns it to the right department.";
      case 'How to report road problems?':
        return "Choose the Roads / Public Works category, give exact location + photos, and submit via the app.";
      case 'Emergency complaint procedure?':
        return "For very urgent threats to safety, call 1902 helpline immediately rather than waiting for normal processing.";
      case 'How to contact someone?':
        return "You can call the 1902 helpline for human support or visit your local municipal office.";
      case 'What if my issue is not resolved?':
        return "You can escalate through higher authorities or lodge a follow-up complaint referencing your GRV ID.";
      case 'Grievance-based feedback':
        return "After resolution, you can rate the response and share feedback to improve services.";
      case 'How to provide feedback?':
        return "Use the feedback option in the app or mention it while talking to helpline staff.";
      case 'follow_up':
        return "Do you have another question? Tap **Yes** to continue or **No** to end this session.";
      case 'No':
        return "Thank you for using the AI Assistant! Goodbye and have a great day.";
      default:
        return "I can’t answer that free-form text yet. Please select one of the buttons below or call 1902 for urgent help.";
    }
  }

  void _handleUserInteraction(String text) {
    if (_currentStep == 'greeting' &&
        _stepOptions['greeting']!.contains(text)) {
      _currentStep = text;
      _addAiMessage(
        _getAiResponse(text),
        options: _stepOptions[text],
      );
    } else if (_stepOptions.values
        .any((list) => list.contains(text)) &&
        _currentStep != 'follow_up' &&
        _currentStep != 'greeting') {
      _addAiMessage(_getAiResponse(text));
      _addAiMessage(
        _getAiResponse('follow_up'),
        options: _stepOptions['follow_up'],
      );
      _currentStep = 'follow_up';
    } else if (_currentStep == 'follow_up' &&
        _stepOptions['follow_up']!.contains(text)) {
      if (text == 'Yes') {
        _startNewConversation();
      } else if (text == 'No') {
        _addAiMessage(_getAiResponse('No'));
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) _startNewConversation();
        });
      }
    } else {
      final List<String>? currentOptions =
      _currentStep == 'follow_up'
          ? _stepOptions[_currentStep]
          : (_stepOptions[_currentStep] ??
          _stepOptions['greeting']);
      _addAiMessage(
        "I received: \"$text\". Please tap one of the options below.",
        options: currentOptions,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding:
          const EdgeInsets.only(top: 12.0, left: 12.0, right: 12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: launchHelpline,
                icon: const Icon(Icons.call, color: Colors.white),
                label: const Text(
                  '1902',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final message = _messages[index];
              final bool isUser = message['type'] == 'user';
              final List<String>? options =
              message['options'] as List<String>?;

              return Column(
                crossAxisAlignment: isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Container(
                    margin:
                    const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth:
                      MediaQuery.of(context).size.width * 0.8,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? Theme.of(context)
                          .primaryColor
                          .withOpacity(0.08)
                          : _aiQuestionColor,
                      borderRadius: BorderRadius.circular(12).copyWith(
                        bottomLeft: isUser
                            ? const Radius.circular(12)
                            : const Radius.circular(2),
                        bottomRight: isUser
                            ? const Radius.circular(2)
                            : const Radius.circular(12),
                      ),
                    ),
                    child: Text(
                      message['text'],
                      style: TextStyle(
                        color: isUser
                            ? Theme.of(context).primaryColor
                            : Colors.black87,
                      ),
                    ),
                  ),
                  if (!isUser && options != null && options.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(
                          top: 6.0, bottom: 6.0),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: options.map((option) {
                          Color buttonBgColor =
                              Colors.grey.shade200;
                          Color buttonFgColor = Colors.black87;

                          if (option == 'Yes') {
                            buttonBgColor = _yesButtonColor;
                            buttonFgColor = Colors.white;
                          } else if (option == 'No') {
                            buttonBgColor = _noButtonColor;
                            buttonFgColor = Colors.white;
                          }

                          final String buttonText =
                          option.contains('. ')
                              ? option.split('. ').last
                              : option;

                          return Padding(
                            padding: const EdgeInsets.only(
                                bottom: 8.0),
                            child: ElevatedButton(
                              onPressed: () => _addUserMessage(option),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: buttonBgColor,
                                foregroundColor: buttonFgColor,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                              ),
                              child: Text(buttonText),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _textController,
                  decoration: InputDecoration(
                    hintText:
                    "Type your question or 'main menu'...",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    contentPadding:
                    const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onSubmitted: (text) {
                    if (text.isNotEmpty) {
                      _addUserMessage(text);
                      _textController.clear();
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.send,
                    color: Theme.of(context).primaryColor),
                onPressed: () {
                  if (_textController.text.isNotEmpty) {
                    _addUserMessage(_textController.text);
                    _textController.clear();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
