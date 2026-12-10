import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'languages.dart';
import 'firebase_service.dart';

class SocialFeedPage extends StatelessWidget {
  final String username;
  const SocialFeedPage({super.key, required this.username});

  void _createPost(BuildContext context) {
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
                  final ok = await LooctabFirebase.createPost(username, capCtrl.text, imagePath: imgPath);
                  if (context.mounted) {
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

  void _openComments(BuildContext context, String postId) {
    final cCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kBg,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SizedBox(
          height: 350,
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
                    LooctabFirebase.addComment(postId, username, cCtrl.text);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: const Text('Looctab Feed', style: TextStyle(color: kDark, fontWeight: FontWeight.bold)),
        actions: [IconButton(icon: const Icon(Icons.add_box_outlined, color: kRed, size: 28), onPressed: () => _createPost(context))],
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
                onPressed: () => _createPost(context),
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
                  if (b64.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(base64Decode(b64), width: double.infinity, height: 260, fit: BoxFit.cover)),
                  if ((p['caption'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 4), child: Text(p['caption'], style: const TextStyle(fontSize: 15))),
                  Row(children: [
                    IconButton(icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: isLiked ? Colors.red : kDark), onPressed: () => LooctabFirebase.togglePostLike(doc.id, isLiked)),
                    Text('${likes.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 12),
                    IconButton(icon: const Icon(Icons.chat_bubble_outline, color: kDark), onPressed: () => _openComments(context, doc.id)),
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
}

class StoryVideoBox extends StatefulWidget {
  final List<int> bytes;
  const StoryVideoBox({super.key, required this.bytes});
  @override
  State<StoryVideoBox> createState() => _StoryVideoBoxState();
}

class StoryVideoBox extends StatefulWidget {
  final List<int>? bytes;
  final String? videoPath;
  const StoryVideoBox({super.key, this.bytes, this.videoPath});
  @override
  State<StoryVideoBox> createState() => _StoryVideoBoxState();
}

class _StoryVideoBoxState extends State<StoryVideoBox> {
  VideoPlayerController? _vc;

  @override
  void initState() {
    super.initState();
    _initVid();
  }

  Future<void> _initVid() async {
    File f;
    if (widget.videoPath != null && widget.videoPath!.isNotEmpty) {
      f = File(widget.videoPath!);
    } else {
      final dir = await getTemporaryDirectory();
      f = File('${dir.path}/story_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await f.writeAsBytes(widget.bytes ?? []);
    }
    final c = VideoPlayerController.file(f);
    await c.initialize();
    c.setLooping(true);
    c.play();
    if (mounted) setState(() => _vc = c);
  }

  @override
  void dispose() {
    _vc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_vc == null || !_vc!.value.isInitialized) {
      return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator(color: Colors.white)));
    }
    return AspectRatio(aspectRatio: _vc!.value.aspectRatio, child: VideoPlayer(_vc!));
  }
}
