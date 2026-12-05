import 'package:flutter/material.dart';
import 'languages.dart';
import 'chat_screens.dart';

void main() => runApp(const LooctabApp());

class LooctabApp extends StatelessWidget {
  const LooctabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looctab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(seedColor: kRed, primary: kRed),
        useMaterial3: true,
      ),
      home: const AccountScreen(),
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _name = TextEditingController();
  final _id = TextEditingController();
  String _lang = 'Hindi (हिन्दी)';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.translate, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 16),
              const Text('Looctab Account', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: kDark)),
              const Text('Apna profile banayein aur kisi bhi bhasha me baat karein.', style: TextStyle(color: kMuted)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Aapka Naam', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _name,
                      decoration: InputDecoration(hintText: 'Naam likhein...', filled: true, fillColor: kBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                    ),
                    const SizedBox(height: 14),
                    const Text('Phone Number ya Username', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _id,
                      decoration: InputDecoration(hintText: 'e.g. +91 9876543210', filled: true, fillColor: kBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                    ),
                    const SizedBox(height: 14),
                    const Text('Meri Bhasha (My Language)', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _lang,
                      decoration: InputDecoration(filled: true, fillColor: kBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                      items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                      onChanged: (v) => setState(() => _lang = v!),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          if (_name.text.trim().isEmpty) return;
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => HomeTabs(
                                userName: _name.text.trim(),
                                userId: _id.text.trim().isEmpty ? '@user' : _id.text.trim(),
                                myLang: _lang,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25))),
                        child: const Text('Account Banayein', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeTabs extends StatefulWidget {
  final String userName, userId, myLang;
  const HomeTabs({super.key, required this.userName, required this.userId, required this.myLang});
  @override
  State<HomeTabs> createState() => _HomeTabsState();
}

class _HomeTabsState extends State<HomeTabs> {
  int _idx = 0;
  late String _myLang;
  final List<Map<String, String>> _friends = [
    {'name': 'Kenji (Japan)', 'lang': 'Japanese (日本語)', 'msg': '了解！地図を送るね。'},
    {'name': 'Lukas (Germany)', 'lang': 'German (Deutsch)', 'msg': 'Hallo! Wie geht es dir?'},
    {'name': 'Omar (UAE)', 'lang': 'Arabic (العربية)', 'msg': 'مرحبا صديقي'},
  ];

  @override
  void initState() {
    super.initState();
    _myLang = widget.myLang;
  }

  void _addFriendDialog() {
    final n = TextEditingController();
    String l = 'English (US/Canada)';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCard,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Naya Dost Jodein', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(controller: n, decoration: InputDecoration(hintText: 'Dost ka naam...', filled: true, fillColor: kBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: l,
                decoration: InputDecoration(filled: true, fillColor: kBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                items: kLangs.keys.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) => setS(() => l = v!),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    if (n.text.trim().isNotEmpty) {
                      setState(() => _friends.insert(0, {'name': n.text.trim(), 'lang': l, 'msg': 'Tap to chat'}));
                      Navigator.pop(ctx);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
                  child: const Text('Add Friend'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _idx,
        children: [
          Scaffold(
            appBar: AppBar(
              backgroundColor: kBg,
              title: const Text('Looctab Chats', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
              actions: [
                TextButton.icon(onPressed: _addFriendDialog, icon: const Icon(Icons.person_add, color: kRed), label: const Text('Add Friend', style: TextStyle(color: kDark, fontWeight: FontWeight.bold))),
              ],
            ),
            body: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _friends.length,
              itemBuilder: (_, i) => Card(
                color: kCard,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: kDark, child: Text(_friends[i]['name']![0], style: const TextStyle(color: Colors.white))),
                  title: Text(_friends[i]['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${_friends[i]['lang']} · ${_friends[i]['msg']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(friendName: _friends[i]['name']!, friendLang: _friends[i]['lang']!))),
                ),
              ),
            ),
          ),
          DirectTranslateTab(fromLang: _myLang),
          Scaffold(
            appBar: AppBar(backgroundColor: kBg, title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22))),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
