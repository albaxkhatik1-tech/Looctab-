import 'dart:async';
import 'dart:convert';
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
    {'role': 'ai', 'text': 'Looctab Gaming Siri Ready! Offline: Camera, Gallery, Alarm, Timer. Online: Kuch bhi poochein!'}
  ];
  bool _listening = false, _thinking = false;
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

      Future<void> _askOnlineAI(String prompt) async {
    setState(() => _thinking = true);
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    try {
                  final base = 'https://generativelanguage.googleapis.com';
      final url = Uri.parse('$base/v1beta/models/gemini-3.5-flash-lite.generateContent?key=$apiKey');
      
      
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': 'Tum Looctab AI ho, ek smart aur helpful assistant. User ki bhasha me jawab do: $prompt'}
              ]
            }
          ]
        }),
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final reply = data['candidates'][0]['content']['parts'][0]['text'];
        await _reply(reply.toString().trim());
      } else {
        await _reply('Error ${res.statusCode}: ${res.body}');
      }
    } catch (_) {
      await _reply('Internet connection check karein.');
    } finally {
      setState(() => _thinking = false);
    }
  }


  Future<void> _handle(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    setState(() => _chat.add({'role': 'user', 'text': text}));
    final c = text.toLowerCase();

    if (c.contains('camera') || c.contains('selfie') || c.contains('कैमरा')) {
      await _reply('Selfie camera khol raha hoon.');
      await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front);
    } else if (c.contains('gallery') || c.contains('photo') || c.contains('गैलरी')) {
      await _reply('Photo gallery khol raha hoon.');
      await _picker.pickImage(source: ImageSource.gallery);
    } else if (c.contains('alarm') || c.contains('अलार्म')) {
      await _reply('Alarm app khol raha hoon.');
      await launchUrl(Uri.parse('content://com.android.deskclock/alarm'));
    } else if (c.contains('timer') || c.contains('second') || c.contains('minute') || c.contains('टाइमर')) {
      final m = RegExp(r'(\d+)').firstMatch(c);
      int val = m != null ? int.parse(m.group(1)!) : 10;
      if (c.contains('min')) val *= 60;
      await _reply('$val second ka gaming timer start!');
      _startTimer(val);
    } else {
      await _askOnlineAI(text);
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
        title: const Row(children: [
          Icon(Icons.sports_esports, color: kRed),
          SizedBox(width: 8),
          Text('Looctab Siri & Gaming AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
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
                TextButton(onPressed: () { _timer?.cancel(); setState(() => _sec = 0); }, child: const Text('STOP', style: TextStyle(color: Colors.amber))),
              ]),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              ActionChip(label: const Text('Selfie'), onPressed: () => _handle('selfie camera')),
              const SizedBox(width: 6),
              ActionChip(label: const Text('Gallery'), onPressed: () => _handle('open gallery')),
              const SizedBox(width: 6),
              ActionChip(label: const Text('10s Timer'), onPressed: () => _handle('10 second timer')),
              const SizedBox(width: 6),
              ActionChip(label: const Text('Alarm'), onPressed: () => _handle('set alarm')),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _chat.length,
              itemBuilder: (_, i) {
                final me = _chat[i]['role'] == 'user';
                return Align(
                  alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: me ? kRed : const Color(0xFF1F2230),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: me ? kRed : Colors.redAccent),
                    ),
                    child: Text(_chat[i]['text']!, style: const TextStyle(color: Colors.white, fontSize: 15)),
                  ),
                );
              },
            ),
          ),
          if (_thinking) const Padding(padding: EdgeInsets.all(6), child: Text('AI soch raha hai...', style: TextStyle(color: Colors.amber))),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [IconButton(icon: const Icon(Icons.add_photo_alternate, color: Colors.white), onPressed: () => _handle('open gallery')),

              Expanded(
                child: TextField(
                  controller: _ctrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: _listening ? 'Siri sun raha hai...' : 'Bolein ya kuch bhi poochein...',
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
