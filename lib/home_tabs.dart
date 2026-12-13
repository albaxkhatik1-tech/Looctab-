import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'languages.dart';
import 'chat_screens.dart';
import 'ai_gaming_tab.dart';
import 'live_users_helper.dart';
import 'settings_tab.dart';
import 'firebase_service.dart';
import 'feed_and_video.dart';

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
  String? _localVideoStoryPath;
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
        _localVideoStoryPath = p.getString('my_video_story');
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
          setState(() => _liveStories = snap.docs.map((d) => d.data() as Map<String, dynamic>).toList());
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
          ListTile(leading: const Icon(Icons.videocam, color: kBubbleMe), title: const Text('Video Story Lagayein'), onTap: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (isVideo == null) return;
    final picker = ImagePicker();
    if (isVideo) {
      final vid = await picker.pickVideo(source: ImageSource.gallery);
      if (vid == null) return;
      final p = await SharedPreferences.getInstance();
      await p.setString('my_video_story', vid.path);
      if (mounted) {
        setState(() => _localVideoStoryPath = vid.path);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video Story lag gayi!')));
      }
      return;
    }

    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 35);
    if (file == null) return;
    final ok = await LooctabFirebase.uploadLiveStory(file.path, widget.username, isVideo: false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Photo Story live ho gayi!' : 'Photo thodi chhoti chunein!')));
    }
  }

  void _viewLocalVideoStory() {
    if (_localVideoStoryPath == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Your Video Story', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final p = await SharedPreferences.getInstance();
                    await p.remove('my_video_story');
                    if (mounted) {
                      setState(() => _localVideoStoryPath = null);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video Story delete ho gayi!')));
                    }
                  },
                ),
                IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
              ]),
            ]),
          ),
          ConstrainedBox(constraints: const BoxConstraints(maxHeight: 420), child: StoryVideoBox(videoPath: _localVideoStoryPath)),
        ]),
      ),
    );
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
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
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
              ]),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: isVideo ? StoryVideoBox(bytes: bytes) : Image.memory(bytes, fit: BoxFit.contain),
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
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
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
                ]),
              ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liveUser = FirebaseAuth.instance.currentUser;
    final displayTitle = (liveUser?.displayName ?? '').isNotEmpty ? liveUser!.displayName! : widget.username;

    final visibleFriends = _friends.where((f) {
      final key = (f['uid'] ?? '').isNotEmpty ? f['uid']! : (f['id'] ?? f['name'] ?? '');
      return !_hiddenIds.contains(key);
    }).toList();

    final q = _search.trim().toLowerCase();
    final list = visibleFriends.where((f) {
      return q.isEmpty ||
          (f['name'] ?? '').toLowerCase().contains(q) ||
          (f['id'] ?? '').toLowerCase().contains(q) ||
          (f['email'] ?? '').toLowerCase().contains(q);
    }).toList();

    final myStory = _liveStories.where((s) => s['uid'] == LooctabFirebase.myUid).toList();
    final hasMyStory = myStory.isNotEmpty || _localVideoStoryPath != null;

    final pages = [
      Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(backgroundColor: kBg, elevation: 0, title: Text(displayTitle, style: const TextStyle(fontWeight: FontWeight.bold, color: kDark))),
        body: ListView(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: TextField(onChanged: (v) => setState(() => _search = v), decoration: InputDecoration(hintText: 'Search name, @id ya email...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: kCard, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          ),
          SizedBox(
            height: 108,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Column(children: [
                  GestureDetector(
                    onTap: () {
                      if (_localVideoStoryPath != null) {
                        _viewLocalVideoStory();
                      } else if (myStory.isNotEmpty) {
                        _viewStory(myStory.first);
                      } else {
                        _uploadStory();
                      }
                    },
                    child: Stack(children: [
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
                    ]),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(width: 68, child: Text(hasMyStory ? 'Your Story' : 'Add Story', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
                ]),
              ),
              ...visibleFriends.map((f) {
                final fStories = _liveStories.where((s) => s['uid'] == f['uid']).toList();
                final hasFStory = fStories.isNotEmpty;
                return Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: GestureDetector(
                    onTap: () { if (hasFStory) _viewStory(fStories.first); },
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: hasFStory ? kRed : Colors.grey.shade300, width: 2.5)),
                        child: CircleAvatar(radius: 26, backgroundColor: kDark, child: Text(f['name']![0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(width: 65, child: Text(f['name']!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11))),
                    ]),
                  ),
                );
              }),
            ]),
          ),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Text('Messages (Hold to Delete ID)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          ...list.map((f) {
            final targetUid = f['uid'] ?? '';
            final isFollowing = _followingUids.contains(targetUid);
            return ListTile(
              onLongPress: () => _deleteUser(f),
              leading: CircleAvatar(radius: 23, backgroundColor: kBubbleMe, child: Text(f['name']![0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              title: Text(f['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${f['id']} · ${f['msg']}', style: const TextStyle(color: kMuted, fontSize: 12)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (targetUid.isNotEmpty)
                  SizedBox(
                    height: 32,
                    child: ElevatedButton(
                      onPressed: () => LooctabFirebase.toggleFollow(targetUid, isFollowing),
                      style: ElevatedButton.styleFrom(backgroundColor: isFollowing ? kCard : kRed, foregroundColor: isFollowing ? kDark : Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      child: Text(isFollowing ? 'Following' : 'Follow', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                IconButton(icon: const Icon(Icons.delete_outline, size: 20, color: kMuted), onPressed: () => _deleteUser(f)),
              ]),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoom(friendName: f['name']!, friendId: targetUid.isNotEmpty ? targetUid : f['id']!, friendLang: _myLang, isOnline: f['online'] == 'true'))),
            );
          }),
        ]),
      ),
      SocialFeedPage(username: displayTitle),
      const AiGamingTab(),
      SettingsTab(userName: displayTitle, userEmail: widget.userEmail, myLang: _myLang, photoPath: _photoPath, onPickPhoto: _pickPhoto, onLangChange: (v) => setState(() => _myLang = v)),
    ];

    return Scaffold(
      body: pages[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        type: BottomNavigationBarType.fixed,
        backgroundColor: kBg,
        selectedItemColor: kDark,
        unselectedItemColor: kMuted,
        onTap: (i) => setState(() => _idx = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.dynamic_feed_outlined), activeIcon: Icon(Icons.dynamic_feed), label: 'Feed'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_outlined), activeIcon: Icon(Icons.auto_awesome), label: 'AI Gaming'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Settings'),
        ],
      ),
    );
  }
}
