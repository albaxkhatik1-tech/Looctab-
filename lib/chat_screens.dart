import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:translator/translator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'languages.dart';
import 'chat_live_helper.dart';

class ChatRoom extends StatefulWidget {
  final String friendName, friendId, friendLang;
  final bool isOnline;
  const ChatRoom({super.key, required this.friendName, required this.friendId, required this.friendLang, this.isOnline = false});
  @override
  State<ChatRoom> createState() => _ChatRoomState();
}

class _ChatRoomState extends State<ChatRoom> {
  final _ctrl = TextEditingController();
  final _trans = GoogleTranslator();
  final _picker = ImagePicker();
  final _speech = stt.SpeechToText();
  late String _targetLang;
  bool _autoTrans = true, _listening = false;
  StreamSubscription? _sub;

  List<Map<String, dynamic>> _msgs = [
    {'me': false, 'orig': 'Hey! Welcome to Looctab chat.', 'trans': 'नमस्ते! Looctab चैट में स्वागत है।', 'liked': false, 'img': null, 'vid': null},
  ];

  @override
  void initState() {
    super.initState();
    _targetLang = kLangs.containsKey(widget.friendLang) ? widget.friendLang : kLangs.keys.first;
    _startListen();
  }

  void _startListen() {
    _sub?.cancel();
    _sub = ChatLiveHelper.listen(widget.friendId, _targetLang, _autoTrans, (list) {
      if (mounted && list.isNotEmpty) setState(() => _msgs = list);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    _ctrl.clear();
    ChatLiveHelper.send(widget.friendId, t, _targetLang);

    setState(() => _msgs.add({'me': true, 'orig': t, 'trans': _autoTrans ? 'Translating...' : '', 'liked': false, 'img': null, 'vid': null}));
    final idx = _msgs.length - 1;
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && idx < _msgs.length) setState(() => _msgs[idx]['seen'] = true);
    });
    if (_autoTrans) {
      try {
        final res = await _trans.translate(t, to: kLangs[_targetLang] ?? 'en');
        if (mounted && idx < _msgs.length) setState(() => _msgs[idx]['trans'] = res.text);
      } catch (_) {
        if (mounted && idx < _msgs.length) setState(() => _msgs[idx]['trans'] = 'Check internet');
      }
    }
  }

  Future<void> _sendMedia(bool isVideo, ImageSource src) async {
    final file = isVideo ? await _picker.pickVideo(source: src) : await _picker.pickImage(source: src);
    if (file != null) {
      setState(() => _msgs.add({'me': true, 'orig': isVideo ? 'Video sent' : 'Photo sent', 'trans': '', 'liked': false, 'img': isVideo ? null : file.path, 'vid': isVideo ? file.path : null}));
      final idx = _msgs.length - 1;
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && idx < _msgs.length) setState(() => _msgs[idx]['seen'] = true);
      });
    }
  }

  void _mic() async {
    if (!_listening && await _speech.initialize()) {
      setState(() => _listening = true);
      _speech.listen(onResult: (v) {
        _ctrl.text = v.recognizedWords;
        if (v.finalResult) {
          setState(() => _listening = false);
          _sendText();
        }
      });
    } else {
      setState(() => _listening = false);
      _speech.stop();
    }
  }

  void _startCall(bool video) {
    final room = widget.friendId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final url = 'https://jit.si{video ? '' : '#config.startWithVideoMuted=true'}';
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0.5,
        titleSpacing: 0,
        title: Row(children: [
          Stack(
            children: [
              CircleAvatar(radius: 18, backgroundColor: kBubbleMe, child: Text(widget.friendName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              Positioned(
                bottom: 0,
                right: 0,
                child: CircleAvatar(radius: 5, backgroundColor: widget.isOnline ? Colors.green : Colors.grey),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.friendName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kDark)),
              Row(children: [
                Icon(Icons.circle, size: 8, color: widget.isOnline ? Colors.green : Colors.grey),
                const SizedBox(width: 4),
                Text(widget.isOnline ? 'Online' : 'Offline', style: TextStyle(fontSize: 11, color: widget.isOnline ? Colors.green : Colors.grey, fontWeight: FontWeight.w600)),
              ]),
            ]),
          ),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.call_outlined, color: kDark), onPressed: () => _startCall(false)),
          IconButton(icon: const Icon(Icons.videocam_outlined, color: kDark), onPressed: () => _startCall(true)),
          GestureDetector(
            onTap: () {
              setState(() => _autoTrans = !_autoTrans);
              _startListen();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: _autoTrans ? kRed : kCard, borderRadius: BorderRadius.circular(15)),
              child: Row(children: [
                Icon(Icons.translate, size: 14, color: _autoTrans ? Colors.white : kDark),
                const SizedBox(width: 4),
                Text(_autoTrans ? 'Auto ON' : 'OFF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _autoTrans ? Colors.white : kDark)),
              ]),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            color: kCard,
            child: DropdownButton<String>(
              value: _targetLang,
              isExpanded: true,
              underline: const SizedBox(),
              items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text('Language: $l', style: const TextStyle(fontSize: 13)))).toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() => _targetLang = v);
                  _startListen();
                }
              },
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final m = _msgs[i];
                final bool me = m['me'];
                final bool seen = m['seen'] == true;
                return GestureDetector(
                  onDoubleTap: () => setState(() => _msgs[i]['liked'] = !m['liked']),
                  onLongPress: () => ChatLiveHelper.showDeleteMenu(context, widget.friendId, m, () => setState(() => _msgs.removeAt(i))),
                  child: Column(
                    crossAxisAlignment: me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                        decoration: BoxDecoration(
                          gradient: me ? const LinearGradient(colors: [Color(0xFF7B2CBF), Color(0xFF3A86FF)]) : null,
                          color: me ? null : kCard,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (m['img'] != null) ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(m['img']), height: 150, fit: BoxFit.cover)),
                          if (m['vid'] != null) Row(children: [const Icon(Icons.videocam, color: Colors.white), const SizedBox(width: 6), Text('Video Attached', style: TextStyle(color: me ? Colors.white : kDark))]),
                          if (m['img'] == null && m['vid'] == null) Text(m['orig'], style: TextStyle(color: me ? Colors.white : kDark, fontSize: 15)),
                          if (m['trans'] != null && m['trans'].toString().isNotEmpty) ...[
                            Divider(height: 12, color: me ? Colors.white38 : Colors.black12),
                            Text(m['trans'], style: TextStyle(color: me ? Colors.white : kBubbleMe, fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                          if (me) ...[
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.done_all, size: 15, color: seen ? Colors.lightBlueAccent : Colors.white60),
                              ],
                            ),
                          ],
                        ]),
                      ),
                      if (m['liked']) const Padding(padding: EdgeInsets.only(bottom: 6), child: Text('❤️', style: TextStyle(fontSize: 13))),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(28)),
            child: Row(children: [
              CircleAvatar(radius: 18, backgroundColor: kRed, child: IconButton(icon: const Icon(Icons.camera_alt, color: Colors.white, size: 18), onPressed: () => _sendMedia(false, ImageSource.camera))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _ctrl, decoration: InputDecoration(hintText: _listening ? 'Listening...' : 'Message...', border: InputBorder.none))),
              IconButton(icon: Icon(_listening ? Icons.mic : Icons.mic_none, color: _listening ? Colors.red : kDark), onPressed: _mic),
              IconButton(icon: const Icon(Icons.photo_outlined, color: kDark), onPressed: () => _sendMedia(false, ImageSource.gallery)),
              IconButton(icon: const Icon(Icons.videocam_outlined, color: kDark), onPressed: () => _sendMedia(true, ImageSource.gallery)),
              IconButton(icon: const Icon(Icons.send, color: kRed), onPressed: _sendText),
            ]),
          ),
        ],
      ),
    );
  }
}
