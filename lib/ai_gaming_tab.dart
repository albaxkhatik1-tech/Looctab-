import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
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
    {'role': 'ai', 'text': 'Looctab Offline Smart AI Ready! Bolein ya likhein: Camera, Selfie, Gallery/Album, Call, SMS, Alarm, Timer, Maps, Calculator, Ya koi bhi hisab (+ - * /)!'},
  ];
  bool _listening = false;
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

  bool _has(String text, List<String> keys) {
    for (final k in keys) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  Future<void> _openBest(List<String> uris, String fallbackMsg) async {
    for (final u in uris) {
      try {
        final ok = await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
        if (ok) return;
      } catch (_) {}
    }
    await _reply(fallbackMsg);
  }

  String? _solveMath(String c) {
    final m = RegExp(r'(\d+)\s*([\+\-\*x\/])\s*(\d+)').firstMatch(c);
    if (m == null) return null;
    final a = double.parse(m.group(1)!);
    final op = m.group(2)!;
    final b = double.parse(m.group(3)!);
    double ans = 0;
    if (op == '+') ans = a + b;
    if (op == '-') ans = a - b;
    if (op == '*' || op == 'x') ans = a * b;
    if (op == '/') ans = b == 0 ? 0 : a / b;
    return 'Jawab: ${ans % 1 == 0 ? ans.toInt() : ans.toStringAsFixed(2)}';
  }

  Future<void> _handle(String raw) async {
    final text = raw.trim();
    final img = _pendingImgPath;
    if (text.isEmpty && img == null) return;
    _ctrl.clear();
    setState(() {
      _pendingImgPath = null;
      _chat.add({'role': 'user', 'text': text.isEmpty ? 'Photo select ki hai' : text, if (img != null) 'img': img});
    });

    if (img != null) {
      await _reply('Photo receive ho gayi hai! Aap ise Looctab Feed ya Chat me bhi share kar sakte hain.');
      return;
    }

    final c = text.toLowerCase();
    final mathAns = _solveMath(c);
    if (mathAns != null) {
      await _reply(mathAns);
      return;
    }

    if (_has(c, ['selfie', 'front cam', 'सेल्फी'])) {
      await _reply('Front selfie camera khol raha hoon.');
      await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front);
    } else if (_has(c, ['cam', 'kemra', 'cemera', 'photo khich', 'कैमरा', 'फोटो खींच'])) {
      await _reply('Camera khol raha hoon.');
      await _picker.pickImage(source: ImageSource.camera);
    } else if (_has(c, ['gal', 'albm', 'album', 'photo', 'pic', 'tasveer', 'गैलरी', 'एल्बम', 'फोटो'])) {
      await _reply('Gallery / Album khol raha hoon.');
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() => _chat.add({'role': 'user', 'text': 'Selected from Gallery', 'img': picked.path}));
      }
    } else if (_has(c, ['vid', 'rec', 'वीडियो'])) {
      await _reply('Video camera khol raha hoon.');
      await _picker.pickVideo(source: ImageSource.camera);
    } else if (_has(c, ['call', 'cal', 'kol', 'phone', 'dial', 'कॉल', 'फ़ोन'])) {
      final numMatch = RegExp(r'(\d{5,13})').firstMatch(c);
      final num = numMatch != null ? numMatch.group(1)! : '';
      await _reply(num.isNotEmpty ? '$num par call laga raha hoon.' : 'Phone dialer khol raha hoon.');
      await launchUrl(Uri.parse('tel:$num'), mode: LaunchMode.externalApplication);
    } else if (_has(c, ['sms', 'msg', 'message', 'massege', 'मैसेज'])) {
      await _reply('SMS Messages app khol raha hoon.');
      await launchUrl(Uri.parse('sms:'), mode: LaunchMode.externalApplication);
    } else if (_has(c, ['alarm', 'alrm', 'elarm', 'अलार्म'])) {
      await _reply('Alarm / Clock khol raha hoon.');
      await _openBest(['content://com.android.deskclock/alarm', 'package:com.google.android.deskclock'], 'Phone ka Clock app kholkar alarm set karein.');
    } else if (_has(c, ['timer', 'timr', 'second', 'sec', 'minute', 'min', 'टाइमर'])) {
      final m = RegExp(r'(\d+)').firstMatch(c);
      int val = m != null ? int.parse(m.group(1)!) : 10;
      if (_has(c, ['min', 'मिनट'])) val *= 60;
      await _reply('$val second ka timer chalu kar diya hai!');
      _startTimer(val);
    } else if (_has(c, ['map', 'loc', 'rasta', 'naksha', 'मैप', 'रास्ता'])) {
      await _reply('Maps khol raha hoon.');
      await _openBest(['geo:0,0?q=', 'https://google.com'], 'Maps available nahi hai.');
    } else if (_has(c, ['calc', 'hisab', 'कैलकुलेटर'])) {
      await _reply('Aap seedha likh kar hisab pooch sakte hain, jaise: 25 * 4 ya 150 + 75');
    } else if (_has(c, ['time', 'samay', 'baje', 'समय', 'टाइम'])) {
      final now = TimeOfDay.now();
      await _reply('Abhi samay hai: ${now.hour}:${now.minute.toString().padLeft(2, '0')}');
    } else if (_has(c, ['date', 'tarikh', 'aaj', 'तारीख', 'आज'])) {
      final d = DateTime.now();
      await _reply('Aaj ki tarikh hai: ${d.day}/${d.month}/${d.year}');
    } else if (_has(c, ['hi', 'hello', 'hey', 'namaste', 'kaise ho', 'नमस्ते'])) {
      await _reply('Namaste! Main Looctab Offline AI hoon. Main aapka Camera, Gallery, Call, Alarm, Timer, Maps aur Math sab offline chala sakta hoon!');
    } else {
      await _reply('Main offline mode me hoon. Aap mujhse Camera, Selfie, Gallery, Call, SMS, Alarm, Timer, Time, Date ya Math (+ - * /) karwa sakte hain!');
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
          const Text('Looctab Offline Smart AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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
          if (_pendingImgPath != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: const Color(0xFF1A1C26),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(_pendingImgPath!), height: 45, width: 45, fit: BoxFit.cover)),
                const SizedBox(width: 10),
                const Expanded(child: Text('Photo select ho gayi', style: TextStyle(color: Colors.white70, fontSize: 12))),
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
                    hintText: _listening ? 'Sun raha hoon...' : 'Bolein ya likhein (Album, Call, Camera...)',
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
