import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'languages.dart';
import 'home_tabs.dart';

void main() => runApp(const LooctabApp());

class LooctabApp extends StatelessWidget {
  const LooctabApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looctab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: kBg, colorScheme: ColorScheme.fromSeed(seedColor: kRed, primary: kRed), useMaterial3: true),
      home: const LoginScreen(),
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
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeTabs(userName: savedName, userEmail: savedEmail, myLang: savedLang ?? _lang)));
    }
  }

  Future<void> _login(String name, String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    await prefs.setString('user_email', email);
    await prefs.setString('user_lang', _lang);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeTabs(userName: name, userEmail: email, myLang: _lang)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.auto_awesome, color: Colors.white, size: 28)),
              const SizedBox(height: 14),
              const Text('Looctab Login', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: kDark)),
              const Text('Instagram & WhatsApp jaisa Global AI Social App', style: TextStyle(color: kMuted)),
              const SizedBox(height: 20),
              TextField(controller: _name, decoration: const InputDecoration(hintText: 'Full Name (e.g. Albax)', filled: true, fillColor: kCard)),
              const SizedBox(height: 10),
              TextField(controller: _email, decoration: const InputDecoration(hintText: 'Gmail / Email ID', filled: true, fillColor: kCard)),
              const SizedBox(height: 10),
              TextField(controller: _pass, obscureText: true, decoration: const InputDecoration(hintText: 'Password', filled: true, fillColor: kCard)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _lang,
                decoration: const InputDecoration(labelText: 'Meri Bhasha', filled: true, fillColor: kCard),
                items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                onChanged: (v) => setState(() => _lang = v!),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (_name.text.trim().isEmpty || _email.text.trim().isEmpty) return;
                    _login(_name.text.trim(), _email.text.trim());
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
                  child: const Text('Email se Login Karein', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final n = _name.text.trim().isEmpty ? 'Looctab User' : _name.text.trim();
                    final e = _email.text.trim().isEmpty ? 'user@gmail.com' : _email.text.trim();
                    _login(n, e);
                  },
                  icon: const Icon(Icons.g_mobiledata, size: 30, color: kRed),
                  label: const Text('Continue with Google Account', style: TextStyle(color: kDark, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
