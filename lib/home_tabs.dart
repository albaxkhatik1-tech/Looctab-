import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'languages.dart';
import 'chat_screens.dart';
import 'ai_gaming_tab.dart';
import 'live_users_helper.dart';
import 'settings_tab.dart';
import 'firebase_service.dart';

class HomeTabs extends StatefulWidget {
  final String username, userEmail, myLang;
  const HomeTabs({super.key, String? username, String? userName, required this.userEmail, required this.myLang})
      : username = username ?? userName ?? 'User';
  @override
  State<HomeTabs> createState() => _HomeTabsState();
}

class _HomeTabsState extends State<HomeTabs> {
  int _idx = 0;
  late String _myLang;
  String? _photoPath;
  String _search = '';

  List<Map<String, String>> _friends = [];
  List<String> _followingUids = [];
  List<String> _hiddenIds = [];
  List<Map<String, dynamic>> _liveStories = [];

  @override
  void initState() {
    super.initState();
    _myLang = widget.myLang;
    _loadAll();
  }

  Future<void> _loadAll() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _photoPath = p.getString('user_photo');
        _hiddenIds = p.getStringList('hidden_users') ?? [];
      });
    }
    listenRealUsers((users) {
      if (mounted) setState(() => _friends = users);
    });
    if (LooctabFirebase.myUid.isNotEmpty) {
      LooctabFirebase.userStream(LooctabFirebase.myUid).listen((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data != null && mounted) {
          setState(() => _followingUids = List<String>.from(data['following'] ?? []));
        }
      });
      LooctabFirebase.getAllStories().listen((snap) {
        if (mounted) {
          setState(() {
            _liveStories = snap.docs.map((d) => d.data() as Map<String, dynamic>).toList();
          });
        }
      });
    }
  }

  Future<void> _deleteUser(Map<String, String> f) async {
    final uid = f['uid'] ?? '';
    final key = uid.isNotEmpty ? uid : (f['id'] ?? f['name'] ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ID Delete karein?'),
        content: Text('${f['name']} ko list se hatana chahte hain?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      final p = await SharedPreferences.getInstance();
      setState(() {
        _hiddenIds.add(key);
        _friends.remove(f);
      });
      await p.setStringList('hidden_users', _hiddenIds);
      if (uid.isNotEmpty) await LooctabFirebase.deleteUserByUid(uid);
    }
  }

  Future<void> _pickPhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (img != null) {
      final p = await SharedPreferences.getInstance();
      await p.setString('user_photo', img.path);
      setState(() => _photoPath = img.path);
    }
  }

  Future<void> _uploadStory() async {
    final isVideo = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo, color: kRed), title: const Text('Photo Story Lagayein'), onTap: () => Navigator.pop(ctx, false)),
          ListTile(leading: const Icon(Icons.videocam, color: kBubbleMe), title: const Text('Short Video Story Lagayein'), onTap: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (isVideo == null) return;
    final picker = ImagePicker();
    final file = isVideo
        ? await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 10))
        : await picker.pickImage(source: ImageSource.gallery, imageQuality: 45);
    if (file == null) return;

    final ok = await LooctabFirebase.uploadLiveStory(file.path, widget.username, isVideo: isVideo);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Story live ho gayi!' : 'File badi hai! Chhoti photo ya 5-7 sec video chunein.'),
      ));
    }
  }

  void _viewStory(Map<String, dynamic> story) {
    final ownerUid = story['uid'] ?? '';
    final isMe = ownerUid == LooctabFirebase.myUid;
    final bool isVideo = story['isVideo'] == true;
    final bytes = base64Decode((isVideo ? story['videoBase64'] : story['imageBase64']) ?? '');
    if (!isMe) LooctabFirebase.markStorySeen(ownerUid, widget.username);

    bool liked = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          backgroundColor: Colors.black,
          insetPadding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isMe ? 'Your Story' : (story['name'] ?? 'Story'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    Row(children: [
                      if (isMe)
                        IconButton(
                          icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await LooctabFirebase.deleteMyStory();
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Story delete ho gayi!')));
                          },
                        ),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
                    ]),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: isVideo ? _StoryVideoBox(bytes: bytes) : Image.memory(bytes, fit: BoxFit.contain),
              ),
              if (isMe)
                StreamBuilder<QuerySnapshot>(
                  stream: LooctabFirebase.getStoryViews(ownerUid),
                  builder: (_, snap) {
                    final views = snap.data?.docs ?? [];
                    return ExpansionTile(
                      collapsedIconColor: Colors.white,
                      iconColor: Colors.white,
                      title: Text('Seen by ${views.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      children: views.map((v) {
                        final vd = v.data() as Map<String, dynamic>;
                        return ListTile(
                          dense: true,
                          title: Text(vd['viewerName'] ?? 'User', style: const TextStyle(color: Colors.white)),
                          subtitle: Text('Time: ${vd['time'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          trailing: vd['liked'] == true ? const Text('❤️', style: TextStyle(fontSize: 18)) : null,
                        );
                      }).toList(),
                    );
                  },
                )
              else
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.red : Colors.white),
                        onPressed: () {
                          setS(() => liked = !liked);
                          LooctabFirebase.markStorySeen(ownerUid, widget.username, liked: liked);
                        },
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.reply, color: Colors.white),
                        label: const Text('Reply in Chat', style: TextStyle(color: Colors.white)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          LooctabFirebase.sendMessage(ownerUid, 'Liked your story!', _myLang);
                        },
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

  void _createPostDialog() {
    final capCtrl = TextEditingController();
    String? imgPath;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Nayi Post Banayein', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(controller: capCtrl, maxLines: 3, decoration: InputDecoration(hintText: 'Kuch likhein...', filled: true, fillColor: kCard, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
            const SizedBox(height: 10),
            if (imgPath != null) ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(imgPath!), height: 140, fit: BoxFit.cover)),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              TextButton.icon(
                icon: const Icon(Icons.photo_library, color: kRed),
                label: const Text('Photo Chunein'),
                onPressed: () async {
                  final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 45);
                  if (f != null) setS(() => imgPath = f.path);
                },
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kBubbleMe, foregroundColor: Colors.white),
                onPressed: () async {
                  Navigator.pop(ctx);
                  final ok = await LooctabFirebase.createPost(widget.username, capCtrl.text, imagePath: imgPath);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Post share ho gayi!' : 'Photo badi hai ya caption khali hai!')));
                  }
                },
                child: const Text('Post'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  void _openComments(String postId) {
    final cCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SizedBox(
          height: 360,
          child: Column(children: [
            const Text('Comments', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Divider(),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: LooctabFirebase.getComments(postId),
                builder: (_, snap) {
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) return const Center(child: Text('Abhi koi comment nahi hai'));
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final d = docs[i].data() as Map<String, dynamic>;
                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(radius: 14, backgroundColor: kBubbleMe, child: Text((d['name'] ?? 'U')[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12))),
                        title: Text(d['name'] ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text(d['text'] ?? '', style: const TextStyle(fontSize: 13)),
                      );
                    },
                  );
                },
              ),
            ),
            Row(children: [
              Expanded(child: TextField(controller: cCtrl, decoration: InputDecoration(hintText: 'Comment likhein...', filled: true, fillColor: kCard, border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none)))),
              IconButton(
                icon: const Icon(Icons.send, color: kRed),
                onPressed: () {
                  if (cCtrl.text.trim().isNotEmpty) {
                    LooctabFirebase.addComment(postId, widget.username, cCtrl.text);
                    cCtrl.clear();
                  }
                },
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _buildFeedPage() {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: const Text('Looctab Feed', style: TextStyle(color: kDark, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.add_box_outlined, color: kRed, size: 28), onPressed: _createPostDialog),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: LooctabFirebase.getPosts(),
        builder: (_, snap) {
          final posts = snap.data?.docs ?? [];
          if (posts.isEmpty) {
            return Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Pehli Post Banayein'),
                onPressed: _createPostDialog,
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: posts.length,
            itemBuilder: (_, i) {
              final doc = posts[i];
              final p = doc.data() as Map<String, dynamic>;
              final likes = List<String>.from(p['likes'] ?? []);
              final isLiked = likes.contains(LooctabFirebase.myUid);
              final isMine = p['uid'] == LooctabFirebase.myUid;
              final b64 = (p['imageBase64'] ?? '').toString();

              return Card(
                color: kCard,
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ListTile(
                    leading: CircleAvatar(backgroundColor: kBubbleMe, child: Text((p['name'] ?? 'U')[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                    title: Text(p['name'] ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: isMine ? IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => LooctabFirebase.deletePost(doc.id)) : null,
                  ),
                  if (b64.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(base64Decode(b64), width: double.infinity, height: 260, fit: BoxFit.cover),
                    ),
                  if ((p['caption'] ?? '').toString().isNotEmpty)
                    Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 4), child: Text(p['caption'], style: const TextStyle(fontSize: 15))),
                  Row(children: [
                    IconButton(
                      icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: isLiked ? Colors.red : kDark),
                      onPressed: () => LooctabFirebase.togglePostLike(doc.id, isLiked),
                    ),
                    Text('${likes.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 12),
                    IconButton(icon: const Icon(Icons.chat_bubble_outline, color: kDark), onPressed: () => _openComments(doc.id)),
                    const Text('Comment'),
                  ]),
                ]),
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleFriends = _friends.where((f) {
      final key = (f['uid'] ?? '').isNotEmpty ? f['uid']! : (f['id'] ?? f['name'] ?? '');
      return !_hiddenIds.contains(key);
    }).toList();

    final list = visibleFriends.where((f) => f['name']!.toLowerCase().contains(_search.toLowerCase()) || f['id']!.toLowerCase().contains(_search.toLowerCase())).toList();
    final myStory = _liveStories.where((s) => s['uid'] == LooctabFirebase.myUid).toList();
    final hasMyStory = myStory.isNotEmpty;

    final pages = [
      Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(backgroundColor: kBg, elevation: 0, title: Text(widget.username, style: const TextStyle(fontWeight: FontWeight.bold, color: kDark))),
        body: ListView(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: TextField(onChanged: (v) => setState(() => _search = v), decoration: InputDecoration(hintText: 'Search users...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: kCard, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          ),
          SizedBox(
            height: 108,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Column(children: [
                  GestureDetector(
                    onTap: () => hasMyStory ? _viewStory(myStory.first) : _uploadStory(),
                    child: Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: hasMyStory ? Colors.purpleAccent : Colors.grey.shade400, width: 2.5)),
                          child: CircleAvatar(radius: 26, backgroundColor: kCard, backgroundImage: _photoPath != null ? FileImage(File(_photoPath!)) : null, child: _photoPath == null ? const Icon(Icons.person, color: kDark) : null),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _uploadStory,
                            child: CircleAvatar(radius: 10, backgroundColor: hasMyStory ? Colors.green : kRed, child: const Icon(Icons.add, size: 14, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(width: 68, child: Text(hasMyStory ? 'Your Story' : 'Add Story', maxLine
