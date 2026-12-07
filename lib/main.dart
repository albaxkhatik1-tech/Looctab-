import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'languages.dart';
import 'home_tabs.dart';
import 'firebase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const LooctabApp());
}

class LooctabApp extends StatelessWidget {
  const LooctabApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looctab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(seedColor: kBubbleMe, primary: kRed),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
      builder: (context, child) => Padding(padding: const EdgeInsets.only(bottom: 42), child: child),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String _lang = 'Hindi (हिन्दी)';

  @override
  void initState() {
    super.initState();
    _checkSavedLogin();
  }

  Future<void> _checkSavedLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('user_name');
    final savedEmail = prefs.getString('user_email');
    final savedLang = prefs.getString('user_lang');
    if (savedName != null && savedEmail != null && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeTabs(userName: savedName, userEmail: savedEmail, myLang: savedLang ?? _lang),
        ),
      );
    }
  }

    Future<void> _login(String name, String email) async {
    final pass = _pass.text.trim().isEmpty ? 'looctab123' : _pass.text.trim();
    final err = await LooctabFirebase.loginOrRegister(email, pass, name);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    await prefs.setString('user_email', email);
    await prefs.setString('user_lang', _lang);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeTabs(userName: name, userEmail: email, myLang: _lang)),
    );
  }

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF7B2CBF), Color(0xFF3A86FF)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.auto_awesome, color: Colors.white, size: 36),
              ),
              const SizedBox(height: 16),
              const Text('Looctab', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: kDark)),
              const Text('Global Social & Live Translation Messenger', style: TextStyle(color: kMuted, fontSize: 13)),
              const SizedBox(height: 28),
              TextField(
                controller: _name,
                decoration: InputDecoration(
                  hintText: 'Username ya Full Name',
                  filled: true,
                  fillColor: kCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                decoration: InputDecoration(
                  hintText: 'Email ID (e.g. name@gmail.com)',
                  filled: true,
                  fillColor: kCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pass,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'Password',
                  filled: true,
                  fillColor: kCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _lang,
                decoration: InputDecoration(
                  labelText: 'Meri Bhasha (105+ Languages)',
                  filled: true,
                  fillColor: kCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                onChanged: (v) => setState(() => _lang = v!),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (_name.text.trim().isEmpty || _email.text.trim().isEmpty) return;
                    _login(_name.text.trim(), _email.text.trim());
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kRed,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Log In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('OR', style: TextStyle(color: kMuted, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _login(_name.text.trim().isEmpty ? 'Looctab User' : _name.text.trim(), 'user@gmail.com'),
                  icon: const Icon(Icons.g_mobiledata, size: 28, color: Colors.red),
                  label: const Text('Continue with Google', style: TextStyle(color: kDark, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _login(_name.text.trim().isEmpty ? 'LinkedIn Member' : _name.text.trim(), 'member@linkedin.com'),
                  icon: const Icon(Icons.business_center, size: 20, color: Colors.blue),
                  label: const Text('Continue with LinkedIn', style: TextStyle(color: kDark, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
