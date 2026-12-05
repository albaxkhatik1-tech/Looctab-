import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'languages.dart';
import 'chat_screens.dart';
import 'social_home_tab.dart';
import 'ai_gaming_tab.dart';

class HomeTabs extends StatefulWidget {
  final String userName, userEmail, myLang;
  const HomeTabs({super.key, required this.userName, required this.userEmail, required this.myLang});
  @override
  State<HomeTabs> createState() => _HomeTabsState();
}

class _HomeTabsState extends State<HomeTabs> {
  int _idx = 0;
  late String _myLang;
  String? _photoPath;

  final List<Map<String, String>> _friends = [
    {'name': 'Kenji (Japan)', 'lang': 'Japanese (日本語)', 'msg': '了解！地図を送るね。'},
    {'name': 'Lukas (Germany)', 'lang': 'German (Deutsch)', 'msg': 'Hallo! Wie geht es dir?'},
    {'name': 'Omar (UAE)', 'lang': 'Arabic (العربية)', 'msg': 'مرحبا صديقي'},
  ];

  @override
  void initState() {
    super.initState();
    _myLang = widget.myLang;
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _photoPath = prefs.getString('user_photo'));
  }

  Future<void> _savePhoto(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_photo', path);
    setState(() => _photoPath = path);
  }

  void _addFriend() {
    final n = TextEditingController();
    String l = 'English (US/Canada)';
    showModalBottomSheet(
      context: context,
      backgroundColor: kCard,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Naya Dost Jodein', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(controller: n, decoration: const InputDecoration(hintText: 'Dost ka naam ya Email...')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: l,
              items: kLangs.keys.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => l = v!,
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () {
                if (n.text.trim().isNotEmpty) {
                  setState(() => _friends.insert(0, {'name': n.text.trim(), 'lang': l, 'msg': 'Tap to chat'}));
                  Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
              child: const Text('Add Friend'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      SocialHomeTab(userName: widget.userName, userId: widget.userEmail, myLang: _myLang, photoPath: _photoPath, onPhotoPicked: _savePhoto),
      Scaffold(
        appBar: AppBar(
          backgroundColor: kBg,
          title: const Text('Looctab Chats', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [TextButton.icon(onPressed: _addFriend, icon: const Icon(Icons.person_add, color: kRed), label: const Text('Add Friend'))],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _friends.length,
          itemBuilder: (_, i) => Card(
            color: kCard,
            child: ListTile(
              leading: CircleAvatar(backgroundColor: kDark, child: Text(_friends[i]['name']![0], style: const TextStyle(color: Colors.white))),
              title: Text(_friends[i]['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(_friends[i]['lang']!),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(friendName: _friends[i]['name']!, friendLang: _friends[i]['lang']!))),
            ),
          ),
        ),
      ),
      const AiGamingTab(),
      DirectTranslateTab(fromLang: _myLang),
      Scaffold(
        appBar: AppBar(backgroundColor: kBg, title: const Text('Settings')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ListTile(
                tileColor: kCard,
                leading: CircleAvatar(
                  backgroundColor: kRed,
                  backgroundImage: _photoPath != null ? FileImage(File(_photoPath!)) : null,
                  child: _photoPath == null ? Text(widget.userName[0].toUpperCase(), style: const TextStyle(color: Colors.white)) : null,
                ),
                title: Text(widget.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(widget.userEmail),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _myLang,
                decoration: const InputDecoration(labelText: 'My Language', filled: true, fillColor: kCard),
                items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                onChanged: (v) => setState(() => _myLang = v!),
              ),
            ],
          ),
        ),
      ),
    ];

    return Scaffold(
      body: pages[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: kRed,
        unselectedItemColor: kMuted,
        onTap: (i) => setState(() => _idx = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.sports_esports), label: 'Siri AI'),
          BottomNavigationBarItem(icon: Icon(Icons.translate), label: 'Translate'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
