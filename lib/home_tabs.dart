import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'languages.dart';
import 'chat_screens.dart';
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
  String _searchQuery = '', _myStory = 'Ready for chat...';
  bool _googleLinked = true, _linkedinLinked = false, _emailLinked = true;

  final List<Map<String, String>> _friends = [
    {'name': 'saiyedikrama7', 'id': '@saiyedikrama75', 'lang': 'Hindi (हिन्दी)', 'msg': 'Seen 2h ago', 'story': 'Noor Al-Qalb'},
    {'name': 'shoaib taher', 'id': '@shoaib_t', 'lang': 'Urdu (اردو)', 'msg': 'Sent a message · 9h', 'story': 'Traveling'},
    {'name': 'Kenji Takahashi', 'id': '@kenji_jp', 'lang': 'Japanese (日本語)', 'msg': '了解！地図を送るね。', 'story': 'Tokyo Night'},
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

  void _addStoryDialog() {
    final c = TextEditingController(text: _myStory);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your Story / Note'),
        content: TextField(controller: c, decoration: const InputDecoration(hintText: 'Apni story likhein...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() => _myStory = c.text.trim().isEmpty ? 'Online' : c.text.trim());
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: kBubbleMe, foregroundColor: Colors.white),
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  void _addNewIdDialog() {
    final n = TextEditingController();
    final id = TextEditingController();
    String l = 'English (US/Canada)';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Nayi ID Jodein (Add Friend)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: n, decoration: const InputDecoration(hintText: 'Naam...', filled: true, fillColor: kCard)),
          const SizedBox(height: 10),
          TextField(controller: id, decoration: const InputDecoration(hintText: 'User ID (e.g. @alex)...', filled: true, fillColor: kCard)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: l,
            decoration: const InputDecoration(filled: true, fillColor: kCard),
            items: kLangs.keys.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => l = v!,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (n.text.trim().isNotEmpty) {
                  setState(() => _friends.insert(0, {
                        'name': n.text.trim(),
                        'id': id.text.trim().isEmpty ? '@${n.text.trim().toLowerCase()}' : id.text.trim(),
                        'lang': l,
                        'msg': 'Tap to chat',
                        'story': 'New',
                      }));
                  Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: kBubbleMe, foregroundColor: Colors.white),
              child: const Text('Add ID'),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _friends.where((f) => f['name']!.toLowerCase().contains(_searchQuery.toLowerCase()) || f['id']!.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    final pages = [
      // PAGE 1: Instagram Home Page (Search ID + Gol Stories + Friends ID List)
      Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: kBg,
          elevation: 0,
          title: Text(widget.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: kDark)),
          actions: [IconButton(icon: const Icon(Icons.person_add_alt_1_outlined, color: kDark), onPressed: _addNewIdDialog)],
        ),
        body: ListView(
          children: [
            // Top Search Bar to find people by ID
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search people by ID or name...',
                  prefixIcon: const Icon(Icons.search, color: kMuted),
                  filled: true,
                  fillColor: kCard,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                ),
              ),
            ),
            // Gol Stories Circles Row
            SizedBox(
              height: 112,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  GestureDetector(
                    onTap: _addStoryDialog,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Column(children: [
                        Stack(children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: kCard,
                            backgroundImage: _photoPath != null ? FileImage(File(_photoPath!)) : null,
                            child: _photoPath == null ? Text(widget.userName[0].toUpperCase(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)) : null,
                          ),
                          const Positioned(bottom: 0, right: 0, child: CircleAvatar(radius: 10, backgroundColor: kRed, child: Icon(Icons.add, size: 14, color: Colors.white))),
                        ]),
                        const SizedBox(height: 4),
                        SizedBox(width: 68, child: Text(_myStory, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: kMuted))),
                      ]),
                    ),
                  ),
                  ..._friends.map((f) => GestureDetector(
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${f['name']} Story: ${f['story']}'))),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: Column(children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF7B2CBF), Color(0xFFFF006E), Color(0xFFFFBE0B)])),
                              child: CircleAvatar(radius: 28, backgroundColor: kDark, child: Text(f['name']![0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 18))),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(width: 68, child: Text(f['name']!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
                          ]),
                        ),
                      )),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text('Messages', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            // Friends ID List -> Click opens Instagram DM Chatting Page
            ...filtered.map((f) => ListTile(
                  leading: CircleAvatar(radius: 24, backgroundColor: kBubbleMe, child: Text(f['name']![0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 18))),
                  title: Text(f['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${f['id']} · ${f['msg']}', style: const TextStyle(color: kMuted, fontSize: 13)),
                  trailing: const Icon(Icons.camera_alt_outlined, color: kMuted),
