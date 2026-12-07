import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'languages.dart';
import 'chat_screens.dart';
import 'ai_gaming_tab.dart';
import 'live_users_helper.dart';
import 'settings_tab.dart';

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
  String _search = '', _story = 'Ready for chat...';

  final List<Map<String, String>> _friends = [
    {'name': 'saiyedikrama7', 'id': '@saiyedikrama75', 'lang': 'Hindi (हिन्दी)', 'msg': 'Seen 2h ago', 'story': 'Noor Al-Qalb'},
    {'name': 'Kenji Takahashi', 'id': '@kenji_jp', 'lang': 'Japanese (日本語)', 'msg': '了解！地図を送るね。', 'story': 'Tokyo'},
    {'name': 'Lukas Weber', 'id': '@lukas_de', 'lang': 'German (Deutsch)', 'msg': 'Hallo! Wie geht es dir?', 'story': 'Berlin'},
    {'name': 'Omar Al-Mansoor', 'id': '@omar_ae', 'lang': 'Arabic (العربية)', 'msg': 'مرحبا صديقي', 'story': 'Dubai'},
  ];

  @override
  void initState() {
    super.initState();
    _myLang = widget.myLang;
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _photoPath = p.getString('user_photo'));
  }

  Future<void> _pickPhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (img != null) {
      final p = await SharedPreferences.getInstance();
      await p.setString('user_photo', img.path);
      setState(() => _photoPath = img.path);
    }
  }

  void _addIdDialog() {
    final n = TextEditingController(), id = TextEditingController();
    String l = 'English (US/Canada)';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Nayi ID Jodein', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: n, decoration: const InputDecoration(hintText: 'Naam...', filled: true, fillColor: kCard)),
          const SizedBox(height: 10),
          TextField(controller: id, decoration: const InputDecoration(hintText: 'User ID (@username)...', filled: true, fillColor: kCard)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(value: l, decoration: const InputDecoration(filled: true, fillColor: kCard), items: kLangs.keys.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => l = v!),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {
              if (n.text.trim().isNotEmpty) {
                setState(() => _friends.insert(0, {'name': n.text.trim(), 'id': id.text.trim().isEmpty ? '@user' : id.text.trim(), 'lang': l, 'msg': 'Tap to chat', 'story': 'New'}));
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: kBubbleMe, foregroundColor: Colors.white),
            child: const Text('Add ID'),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _friends.where((f) => f['name']!.toLowerCase().contains(_search.toLowerCase()) || f['id']!.toLowerCase().contains(_search.toLowerCase())).toList();

    final pages = [
      Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(backgroundColor: kBg, elevation: 0, title: Text(widget.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: kDark)), actions: [IconButton(icon: const Icon(Icons.person_add_alt_1_outlined, color: kDark), onPressed: _addIdDialog)]),
        body: ListView(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: TextField(onChanged: (v) => setState(() => _search = v), decoration: InputDecoration(hintText: 'Search people by ID...', prefixIcon: const Icon(Icons.search, color: kMuted), filled: true, fillColor: kCard, border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none))),
          ),
          SizedBox(
            height: 105,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Column(children: [
                  CircleAvatar(radius: 28, backgroundColor: kCard, backgroundImage: _photoPath != null ? FileImage(File(_photoPath!)) : null, child: _photoPath == null ? Text(widget.userName[0].toUpperCase(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)) : null),
                  const SizedBox(height: 4),
                  SizedBox(width: 65, child: Text(_story, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: kMuted))),
                ]),
              ),
              ..._friends.map((f) => Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Column(children: [
                      Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF7B2CBF), Color(0xFFFF006E)])), child: CircleAvatar(radius: 26, backgroundColor: kDark, child: Text(f['name']![0].toUpperCase(), style: const TextStyle(color: Colors.white)))),
                      const SizedBox(height: 4),
                      SizedBox(width: 65, child: Text(f['name']!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
                    ]),
                  )),
            ]),
          ),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Text('Messages', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          ...list.map((f) => ListTile(
                leading: CircleAvatar(radius: 23, backgroundColor: kBubbleMe, child: Text(f['name']![0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                title: Text(f['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${f['id']} · ${f['msg']}', style: const TextStyle(color: kMuted, fontSize: 12)),
                trailing: const Icon(Icons.camera_alt_outlined, color: kMuted),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(friendName: f['name']!, friendId: f['id']!, friendLang: f['lang']!))),
              )),
        ]),
      ),
      const AiGamingTab(),
      SettingsTab(userName: widget.userName, userEmail: widget.userEmail, myLang: _myLang, photoPath: _photoPath, onPickPhoto: _pickPhoto, onLangChange: (v) => setState(() => _myLang = v)),
    ];

    return Scaffold(
      body: pages[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        backgroundColor: kBg,
        selectedItemColor: kDark,
        unselectedItemColor: kMuted,
        onTap: (i) => setState(() => _idx = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_outlined), activeIcon: Icon(Icons.auto_awesome), label: 'Looctab AI'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Settings'),
        ],
      ),
    );
  }
}
