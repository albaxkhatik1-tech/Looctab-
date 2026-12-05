import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:translator/translator.dart';
import 'languages.dart';

class SocialHomeTab extends StatefulWidget {
  final String userName, userId, myLang;
  final String? photoPath;
  final Function(String) onPhotoPicked;

  const SocialHomeTab({
    super.key,
    required this.userName,
    required this.userId,
    required this.myLang,
    required this.photoPath,
    required this.onPhotoPicked,
  });

  @override
  State<SocialHomeTab> createState() => _SocialHomeTabState();
}

class _SocialHomeTabState extends State<SocialHomeTab> {
  final _postCtrl = TextEditingController();
  final _picker = ImagePicker();
  final _trans = GoogleTranslator();

  final List<Map<String, String>> _posts = [
    {
      'author': 'Kenji Takahashi',
      'handle': '@kenji_jp · Tokyo',
      'text': '東京の夜景はとても綺麗です！Looctabで世界中の友達と話せるのが嬉しい。',
      'translated': '',
    },
    {
      'author': 'Lukas Weber',
      'handle': '@lukas_de · Berlin',
      'text': 'Guten Abend zusammen! Wer möchte heute Abend auf Deutsch oder Hindi chatten?',
      'translated': '',
    },
  ];

  Future<void> _pickProfilePhoto() async {
    final img = await _picker.pickImage(source: ImageSource.gallery);
    if (img != null) {
      widget.onPhotoPicked(img.path);
    }
  }

  void _addPost() {
    if (_postCtrl.text.trim().isEmpty) return;
    setState(() {
      _posts.insert(0, {
        'author': widget.userName,
        'handle': '${widget.userId} · Just now',
        'text': _postCtrl.text.trim(),
        'translated': '',
      });
      _postCtrl.clear();
    });
  }

  Future<void> _translatePost(int index) async {
    final code = kLangs[widget.myLang] ?? 'hi';
    final res = await _trans.translate(_posts[index]['text']!, to: code);
    setState(() {
      _posts[index]['translated'] = res.text;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: const Text('Looctab Home', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: kDark)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Instagram-style Profile Header Card with Photo Upload
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _pickProfilePhoto,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: kRed,
                        backgroundImage: widget.photoPath != null ? FileImage(File(widget.photoPath!)) : null,
                        child: widget.photoPath == null
                            ? Text(widget.userName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold))
                            : null,
                      ),
                      const Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(radius: 11, backgroundColor: kDark, child: Icon(Icons.camera_alt, size: 12, color: Colors.white)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.userName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kDark)),
                      Text(widget.userId, style: const TextStyle(color: kMuted, fontSize: 13)),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: _pickProfilePhoto,
                        child: const Text('Photo badalne ke liye tap karein', style: TextStyle(color: kRed, fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Create Post Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _postCtrl,
                    decoration: const InputDecoration(hintText: 'Apna status ya post share karein...', border: InputBorder.none),
                  ),
                ),
                ElevatedButton(
                  onPressed: _addPost,
                  style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
                  child: const Text('Post'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Social Feed Posts with Instant Translate
          ...List.generate(_posts.length, (i) {
            final p = _posts[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(radius: 18, backgroundColor: kDark, child: Text(p['author']![0], style: const TextStyle(color: Colors.white))),
                      const SizedBox(width: 10),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p['author']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(p['handle']!, style: const TextStyle(fontSize: 11, color: kMuted)),
                      ]),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(p['text']!, style: const TextStyle(fontSize: 15, color: kDark)),
                  if (p['translated']!.isNotEmpty) ...[
                    const Divider(height: 16),
                    Text(p['translated']!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kRed)),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _translatePost(i),
                      icon: const Icon(Icons.translate, size: 16, color: kRed),
                      label: const Text('See Translation', style: TextStyle(color: kRed, fontSize: 12)),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
