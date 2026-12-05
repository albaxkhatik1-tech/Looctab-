import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:translator/translator.dart';

void main() {
  runApp(const LooctabApp());
}

// Premium Colors matching your design (Warm Off-White + Deep Crimson Red)
const Color kBgColor = Color(0xFFF7F5F0);
const Color kCardColor = Color(0xFFFFFFFF);
const Color kBubbleSender = Color(0xFFEBE7DF);
const Color kCrimsonRed = Color(0xFF9E1B24);
const Color kTextDark = Color(0xFF1E1E1E);
const Color kTextMuted = Color(0xFF6E6D68);

// Complete Global + Indian Languages List
const Map<String, String> kAllLanguages = {
  'English (US / Canada)': 'en',
  'Hindi (हिन्दी)': 'hi',
  'Gujarati (ગુજરાતી)': 'gu',
  'Marathi (मराठी)': 'mr',
  'Tamil (தமிழ்)': 'ta',
  'Urdu (اردو)': 'ur',
  'Bengali (বাংলা)': 'bn',
  'Punjabi (ਪੰਜਾਬੀ)': 'pa',
  'Telugu (తెలుగు)': 'te',
  'Kannada (ಕನ್ನಡ)': 'kn',
  'Malayalam (മലയാളം)': 'ml',
  'Chinese (中文)': 'zh-cn',
  'Japanese (日本語)': 'ja',
  'Korean (한국어)': 'ko',
  'Thai (ไทย)': 'th',
  'German (Deutsch)': 'de',
  'Russian (Русский)': 'ru',
  'Ukrainian (Українська)': 'uk',
  'Arabic (العربية)': 'ar',
  'Spanish (Español)': 'es',
  'French (Français)': 'fr',
};

class LooctabApp extends StatelessWidget {
  const LooctabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looctab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: kBgColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kCrimsonRed,
          primary: kCrimsonRed,
          surface: kBgColor,
        ),
        useMaterial3: true,
      ),
      home: const AccountGateScreen(),
    );
  }
}

// 1. User Account Creation Screen
class AccountGateScreen extends StatefulWidget {
  const AccountGateScreen({super.key});

  @override
  State<AccountGateScreen> createState() => _AccountGateScreenState();
}

class _AccountGateScreenState extends State<AccountGateScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneOrIdCtrl = TextEditingController();
  String _myLang = 'Hindi (हिन्दी)';

  void _createAccount() {
    if (_nameCtrl.text.trim().isEmpty) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainNavigationScreen(
          userName: _nameCtrl.text.trim(),
          userId: _phoneOrIdCtrl.text.trim().isEmpty
              ? '@${_nameCtrl.text.trim().toLowerCase().replaceAll(' ', '')}'
              : _phoneOrIdCtrl.text.trim(),
          defaultLanguage: _myLang,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: kCrimsonRed,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.translate, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Looctab Account',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: kTextDark),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Apna profile banayein aur duniya bhar ke doston se apni bhasha me baat karein.',
                  style: TextStyle(fontSize: 15, color: kTextMuted),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: kCardColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Aapka Naam', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          hintText: 'Apna naam likhein...',
                          filled: true,
                          fillColor: kBgColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Username ya Phone Number', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _phoneOrIdCtrl,
                        decoration: InputDecoration(
                          hintText: 'e.g. +91 9876543210 ya @username',
                          filled: true,
                          fillColor: kBgColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Aapki Apni Bhasha (My Language)', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _myLang,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: kBgColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: kAllLanguages.keys.map((lang) {
                          return DropdownMenuItem(value: lang, child: Text(lang));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _myLang = val);
                        },
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _createAccount,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kCrimsonRed,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                          ),
                          child: const Text('Account Banayein & Shuru Karein', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 2. Main Bottom Navigation (Chats, Translate, Settings)
class MainNavigationScreen extends StatefulWidget {
  final String userName;
  final String userId;
  final String defaultLanguage;

  const MainNavigationScreen({
    super.key,
    required this.userName,
    required this.userId,
    required this.defaultLanguage,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  late String _myLanguage;

  final List<Map<String, String>> _friends = [
    {'name': 'Kenji Takahashi', 'id': '@kenji_jp', 'lang': 'Japanese (日本語)', 'lastMsg': '了解！地図を送るね。'},
    {'name': 'Lukas Weber', 'id': '@lukas_de', 'lang': 'German (Deutsch)', 'lastMsg': 'Hallo! Wie geht es dir?'},
    {'name': 'Omar Al-Mansoor', 'id': '@omar_ae', 'lang': 'Arabic (العربية)', 'lastMsg': 'مرحبا صديقي'},
  ];

  @override
  void initState() {
    super.initState();
    _myLanguage = widget.defaultLanguage;
  }

  void _addNewFriend(String name, String id, String lang) {
    setState(() {
      _friends.insert(0, {
        'name': name,
        'id': id.startsWith('@') ? id : '@$id',
        'lang': lang,
        'lastMsg': 'Tap to start translated chat',
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ChatsListScreen(
        friends: _friends,
        myLanguage: _myLanguage,
        onAddFriend: _addNewFriend,
      ),
      DirectTranslateScreen(defaultFrom: _myLanguage),
      SettingsScreen(
        userName: widget.userName,
        userId: widget.userId,
        myLanguage: _myLanguage,
        onLanguageChanged: (newLang) => setState(() => _myLanguage = newLang),
      ),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: kCardColor,
          border: Border(top: BorderSide(color: Color(0xFFE5E2DC), width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          backgroundColor: kCardColor,
          selectedItemColor: kCrimsonRed,
          unselectedItemColor: kTextMuted,
          elevation: 0,
          onTap: (idx) => setState(() => _currentIndex = idx),
          items: const [
