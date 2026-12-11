import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'languages.dart';

class AiGamingTab extends StatefulWidget {
  const AiGamingTab({super.key});
  @override
  State<AiGamingTab> createState() => _AiGamingTabState();
}

class _AiGamingTabState extends State<AiGamingTab> {
  final _ctrl = TextEditingController();
  final _picker = ImagePicker();
  final _speech = stt.SpeechToText();
  final _tts = FlutterTts();
  final List<Map<String, String>> _chat = [
    {'role': 'ai', 'text': 'Looctab AI Ready! Photo bhejein, voice bolein ya kuch bhi poochein—main aapki har baat samajhkar jawab doonga!'},
  ];
  bool _listening = false, _thinking = false;
  String? _pendingImgPath;
  Timer? _timer;
  int _sec = 0;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('hi-IN');
  }

  Future<void> _reply(String msg) async {
    setState(() => _chat.add({'role': 'ai', 'text': msg}));
    await _tts.speak(msg);
  }

  void _startTimer(int s) {
    _timer?.cancel();
    setState(() => _sec = s);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_sec > 1) {
        setState(() => _sec--);
      } else {
        t.cancel();
        setState(() => _sec = 0);
        _reply('Time up! Timer poora ho gaya.');
      }
    });
  }

  Future<void> _askOnlineAI(String prompt, {String? imgPath}) async {
    setState(() => _thinking = true);
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    if (apiKey.isEmpty) {
      setState(() => _thinking = false);
      await _reply('GitHub Secrets me GEMINI_API_KEY missing hai.');
      return;
    }
    const models = ['gemini-3.5-flash-lite', 'gemini-3.8-flash', 'gemini-3.5-flash-lite'];
    try {
      final List<Map<String, dynamic>> parts = [
        {
          'text': 'Tum Looctab ke smart AI assistant ho. User agar spelling mistake kare ya tooti-phooti Hinglish me likhe to bhi uska asli matlab samajhkar seedha, helpful aur friendly jawab do: ${prompt.isEmpty ? "Is photo ke baare me detail me batao." : prompt}'
        }
      ];
      if (imgPath != null && imgPath.isNotEmpty) {
        final bytes = await File(imgPath).readAsBytes();
        parts.add({
          'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(bytes)}
        });
      }

      String lastErr = 'Server busy, ek baar phir poochein.';
      for (int i = 0; i < models.length; i++) {
        final m = models[i];
        final uri = Uri.https('googleapis.com', '/v1beta/models/$m:generateContent', {'key': apiKey});
        final res = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {'parts': parts}
            ]
          }),
        ).timeout(const Duration(seconds: 45));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final reply = data['candidates'][0]['content']['parts'][0]['text'];
          await _reply(reply.toString().trim());
          return;
        }
        if (res.statusCode == 503) {
          await Future.delayed(const Duration(seconds: 2));
        }
        lastErr = 'Error ${res.statusCode}: ${res.body}';
      }
      await _reply(lastErr);
    } catch (e) {
      await _reply('Network slow hai, dobara try karein.');
    } finally {
      if (mounted) setState(() => _thinking = false);
    }
  }

  Future<void> _handle(String raw) async {
    final text = raw.trim();
    final img = _pendingImgPath;
    if (text.isEmpty && img == null) return;
    _ctrl.clear();
    setState(() {
      _pendingImgPath = null;
      _chat.add({'role': 'user', 'text': text.isEmpty ? 'Photo bheji hai' : text, if (img != null) 'img': img});
    });
    final c = text.toLowerCase();

    if (img == null && (c.contains('camera') || c.contains('selfie') || c.contains('कैमरा'))) {
      await _reply('Selfie camera khol raha hoon.');
      await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front);
    } else if (img == null && (c.contains('gallery') || c.contains('album') || c.contains('गैलरी'))) {
      await _reply('Gallery khol raha hoon.');
      await launchUrl(Uri.parse('content://media/internal/images/media'), mode: LaunchMode.externalApplication);
    } else if (img == null && (c.contains('alarm') || c.contains('अलार्म'))) {
      await _reply('Alarm khol raha hoon.');
      await launchUrl(Uri.parse('content://com.android.deskclock/alarm'));
    } else if (img == null && (c.contains('timer') || c.contains('second') || c.contains('minute') || c.contains('टाइमर'))) {
      final m = RegExp(r'(\d+)').firstMatch(c);
      int val = m != null ? int.parse(m.group(1)!) : 10;
      if (c.contains('min')) val *= 60;
      await _reply('$val second ka timer start!');
      _startTimer(val);
    } else {
      await _askOnlineAI(text, imgPath: img);
    }
  }

  void _mic() async {
    if (!_listening) {
      if (await _speech.initialize()) {
        setState(() => _listening = true);
        _speech.listen(localeId: 'hi_IN', onResult: (v) {
          _ctrl.text = v.recognizedWords;
          if (v.finalResult) {
            setState(() => _listening = false);
            _handle(v.recognizedWords);
          }
        });
      }
    } else {
      setState(() => _listening = false);
      _speech.stop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF12131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1C26),
        title: Row(children: [
          Icon(Icons.auto_awesome, color: kRed),
          const SizedBox(width: 8),
          const Text('Looctab Smart AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
      ),
      body: Column(
        children: [
          if (_sec > 0)
            Container(
              color: kRed,
              padding: const EdgeInsets.all(10),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('LIVE TIMER: $_sec sec', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                TextButton(onPressed: () { _timer?.cancel(); setState(() => _sec = 0); }, child: const Text('STOP', style: TextStyle(color: Colors.white))),
              ]),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _chat.length,
              itemBuilder: (_, i) {
                final item = _chat[i];
                final me = item['role'] == 'user';
                return Align(
                  alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                    decoration: BoxDecoration(
                      color: me ? kRed : const Color(0xFF1F2230),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: me ? kRed : Colors.redAccent),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (item['img'] != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(item['img']!), height: 140, fit: BoxFit.cover)),
                        ),
                      Text(item['text']!, style: const TextStyle(color: Colors.white, fontSize: 15)),
                    ]),
                  ),
                );
              },
            ),
          ),
          if (_thinking) const Padding(padding: EdgeInsets.all(6), child: Text('AI soch raha hai...', style: TextStyle(color: Colors.white70))),
          if (_pendingImgPath != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: const Color(0xFF1A1C26),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(_pendingImgPath!), height: 45, width: 45, fit: BoxFit.cover)),
                const SizedBox(width: 10),
                const Expanded(child: Text('Photo select ho gayi (Sawal likhein ya Send dabayein)', style: TextStyle(color: Colors.white70, fontSize: 12))),
                IconButton(icon: const Icon(Icons.close, color: Colors.redAccent), onPressed: () => setState(() => _pendingImgPath = null)),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.add_photo_alternate, color: Colors.white),
                onPressed: () async {
                  final f = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 45);
                  if (f != null) setState(() => _pendingImgPath = f.path);
                },
              ),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: _listening ? 'Sun raha hoon...' : 'Kuch bhi poochein ya photo bhejein...',
                    hintStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFF1F2230),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(backgroundColor: _listening ? Colors.amber : kRed, child: IconButton(icon: Icon(_listening ? Icons.mic : Icons.mic_none, color: Colors.white), onPressed: _mic)),
              const SizedBox(width: 6),
              CircleAvatar(backgroundColor: kRed, child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: () => _handle(_ctrl.text))),
            ]),
          ),
        ],
      ),
    );
  }
}
