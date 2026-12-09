import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'languages.dart';
import 'chat_screens.dart';
import 'ai_gaming_tab.dart';
import 'live_users_helper.dart';
import 'settings_tab.dart';
import 'firebase_service.dart';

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
  String? _storyPath;
  String _search = '';

  List<Map<String, String>> _friends = [];
  List<String> _followingUids = [];

  @override
  void initState() {
    super.initState();
    _myLang = widget.myLang;
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    listenRealUsers((users) { if (mounted) setState(() => _friends = users); });
    if (LooctabFirebase.myUid.isNotEmpty) {
      LooctabFirebase.userStream(LooctabFirebase.myUid).listen((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data != null && mounted) {
          setState(() => _followingUids = List<String>.from(data['following'] ?? []));
        }
      });
    }
    final p = await SharedPreferences.getInstance();
    setState(() {
      _photoPath = p.getString('user_photo');
      _storyPath = p.getString('user_story');
    });
  }

  Future<void> _pickPhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (img != null) {
      final p = await SharedPreferences.getInstance();
      await p.setString('user_photo', img.path);
      setState(() => _photoPath = img.path);
    }
  }

  Future<void> _pickStory() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (img != null) {
      final p = await SharedPreferences.getInstance();
      await p.setString('user_story', img.path);
      setState(() => _storyPath = img.path);
    }
  }

  void _openStory() {
    if (_storyPath == null) {
      _pickStory();
      return;
    }
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Image.file(File(_storyPath!), fit: BoxFit.contain),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context)),
            ),
          ],
        ),
      ),
    );
  }

  void _addIdDialog() {
    final n = TextEditingController(), id = TextEditingController();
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
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {
              if (n.text.trim().isNotEmpty) {
                setState(() => _friends.insert(0, {'uid': '', 'name': n.text.trim(), 'id': id.text.trim().isEmpty ? '@user' : id.text.trim(), 'lang': 'Hindi (हिन्दी)', 'msg': 'Tap to chat', 'story': 'New'}));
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
    final hasStory = _storyPath != null;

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
            height: 108,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Column(children: [
                  GestureDetector(
                    onTap: _openStory,
                    child: Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: hasStory ? Colors.green : Colors.grey.shade400, width: 2.5)),
                          child: CircleAvatar(radius: 26, backgroundColor: kCard, backgroundImage: _photoPath != null ? FileImage(File(_photoPath!)) : null, child: _photoPath == null ? Text(widget.userName[0].toUpperCase(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)) : null),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _pickStory,
                            child: CircleAvatar(radius: 10, backgroundColor: hasStory ? Colors.green : kRed, child: Icon(hasStory ? Icons.circle : Icons.add, size: hasStory ? 8 : 14, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(width: 68, child: Text(hasStory ? 'Your Story' : 'Add Story', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: hasStory ? Colors.green : kMuted))),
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
          ...list.map((f) {
            final targetUid = f['uid'] ?? '';
            final isFollowing = _followingUids.contains(targetUid);
            return ListTile(
              leading: CircleAvatar(radius: 23, backgroundColor: kBubbleMe, child: Text(f['name']![0].toUpperCase(), style: const TextStyle(color: Colors.white))),
              title: Text(f['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${f['id']} · ${f['msg']}', style: const TextStyle(color: kMuted, fontSize: 12)),
              trailing: targetUid.isEmpty
                  ? const Icon(Icons.camera_alt_outlined, color: kMuted)
                  : SizedBox(
                      height: 32,
                      child: ElevatedButton(
                        onPressed: () => LooctabFirebase.toggleFollow(targetUid, isFollowing),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isFollowing ? kCard : kRed,
                          foregroundColor: isFollowing ? kDark : Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(isFollowing ? 'Following' : 'Follow', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(friendName: f['name']!, friendId: f['id']!, friendLang: f['lang']!))),
            );
          }),
        ]),
      ),
      const AiGamingTab(),
