import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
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
    {'role': 'ai', 'text': 'Looctab Offline Smart AI Ready! Kisi bhi contact ko call karein ya koi bhi app kholein (Camera, Album, Calendar, Calculator, Alarm, Timer, Maps, Settings)!'},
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

  String _norm(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '')
        .replaceAll('ph', 'f')
        .replaceAll('ee', 'i')
        .replaceAll('oo', 'u')
        .replaceAll('k', 'c')
        .replaceAll('q', 'c');
  }

  int _scoreMatch(String query, String candidate) {
    final q = _norm(query);
    final c = _norm(candidate);
    if (q.isEmpty || c.isEmpty) return 0;
    if (c == q) return 100;
    if (c.contains(q) || q.contains(c)) return 85;
    if (q.length >= 4 && c.length >= 4 && c.startsWith(q.substring(0, 4))) return 70;
    int shared = 0;
    final used = <int>{};
    for (int i = 0; i < q.length; i++) {
      for (int j = 0; j < c.length; j++) {
        if (!used.contains(j) && q[i] == c[j]) {
          used.add(j);
          shared++;
          break;
        }
      }
    }
    final ratio = (shared * 100) ~/ (q.length > c.length ? q.length : c.length);
    return ratio >= 70 ? ratio : 0;
  }

  Future<bool> _launchInstalledApp(List<String> nameHints, {List<String> pkgHints = const []}) async {
    if (!Platform.isAndroid) return false;
    try {
      final apps = await InstalledApps.getInstalledApps(false, true);
      for (final pkg in pkgHints) {
        for (final app in apps) {
          if (app.packageName.toLowerCase().contains(pkg)) {
            final ok = await InstalledApps.startApp(app.packageName);
            if (ok == true) return true;
          }
        }
      }
      for (final hint in nameHints) {
        for (final app in apps) {
          final n = app.name.toLowerCase();
          final p = app.packageName.toLowerCase();
          if (n.contains(hint) || p.contains(hint) || _scoreMatch(hint, n) >= 75) {
            final ok = await InstalledApps.startApp(app.packageName);
            if (ok == true) return true;
          }
        }
      }
    } catch (_) {}
    return false;
  }

  Future<void> _callFriendOrDial(String c) async {
    final numMatch = RegExp(r'(\d{5,13})').firstMatch(c);
    if (numMatch != null) {
      final num = numMatch.group(1)!;
      await _reply('$num par call laga raha hoon.');
      await launchUrl(Uri.parse('tel:$num'), mode: LaunchMode.externalApplication);
      return;
    }

    String target = c
        .replaceAll(RegExp(r'\b(call|calling|cal|kol|phone|dial|app|karo|kar|ko|please|plz|bhai|dost|friend|laga|lagao|mila)\b'), '')
        .trim();

    if (target.isNotEmpty) {
      final granted = await FlutterContacts.requestPermission(readonly: true);
      if (granted) {
        final contacts = await FlutterContacts.getContacts(withProperties: true);
        Contact? best;
        int bestScore = 0;
        for (final ct in contacts) {
          if (ct.phones.isEmpty) continue;
          final fullScore = _scoreMatch(target, ct.displayName);
          int wordScore = 0;
          for (final w in ct.displayName.split(RegExp(r'\s+'))) {
            final s = _scoreMatch(target, w);
            if (s > wordScore) wordScore = s;
          }
          final top = fullScore > wordScore ? fullScore : wordScore;
          if (top > bestScore) {
            bestScore = top;
            best = ct;
          }
        }
        if (best != null && bestScore >= 70) {
          final phone = best.phones.first.number.replaceAll(RegExp(r'[^0-9+]'), '');
          await _reply('${best.displayName} ko call laga raha hoon.');
          await launchUrl(Uri.parse('tel:$phone'), mode: LaunchMode.externalApplication);
          return;
        }
        await _reply('Contacts me "$target" nahi mila, dialer khol raha hoon.');
      } else {
        await _reply('Contacts permission allow karein taki naam se call lag sake.');
      }
    } else {
      await _reply('Phone dialer khol raha hoon.');
    }

    if (!await _launchInstalledApp(['phone', 'dialer', 'contacts'], pkgHints: ['dialer', 'telecom', 'contacts'])) {
      await launchUrl(Uri.parse('tel:'), mode: LaunchMode.externalApplication);
    }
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
      await _reply('Photo receive ho gayi hai! Aap ise Looctab Feed ya Chat me share kar sakte hain.');
      return;
    }

    final c = text.toLowerCase();
    final mathAns = _solveMath(c);
    if (mathAns != null) {
      await _reply(mathAns);
      return;
    }

    if (_has(c, ['calendar', 'calender', 'tarikh app', 'कैलेंडर'])) {
      await _reply('Calendar app khol raha hoon.');
      if (!await _launchInstalledApp(['calendar'], pkgHints: ['calendar'])) {
        await launchUrl(Uri.parse('content://com.android.calendar/time/'), mode: LaunchMode.externalApplication);
      }
    } else if (_has(c, ['calculator', 'calc', 'hisab app', 'कैलकुलेटर'])) {
      await _reply('Calculator app khol raha hoon.');
      if (!await _launchInstalledApp(['calculator'], pkgHints: ['calculator'])) {
        await _reply('Calculator app nahi mila, aap seedha likh kar hisab pooch sakte hain.');
      }
    } else if (_has(c, ['selfie', 'front cam', 'सेल्फी'])) {
      await _reply('Front selfie camera khol raha hoon.');
      await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front);
    } else if (_has(c, ['cam', 'kemra', 'cemera', 'कैमरा'])) {
      await _reply('Camera app khol raha hoon.');
      if (!await _launchInstalledApp(['camera'], pkgHints: ['camera', 'cam'])) {
        await _picker.pickImage(source: ImageSource.camera);
      }
    } else if (_has(c, ['gal', 'albm', 'album', 'photos', 'गैलरी', 'एल्बम'])) {
      await _reply('Albums / Gallery app khol raha hoon.');
      if (!await _launchInstalledApp(['album', 'albums', 'gallery', 'photos'], pkgHints: ['vivo.gallery', 'miui.gallery', 'sec.android.gallery', 'gallery', 'album', 'photos'])) {
        await _picker.pickImage(source: ImageSource.gallery);
      }
    } else if (_has(c, ['call', 'cal', 'kol', 'phone', 'dial', 'कॉल', 'फ़ोन'])) {
      await _callFriendOrDial(c);
    } else if (_has(c, ['sms', 'msg', 'message', 'massege', 'मैसेज'])) {
      await _reply('Messages app khol raha hoon.');
      if (!await _launchInstalledApp(['messages', 'messaging'], pkgHints: ['mms', 'messaging'])) {
        await launchUrl(Uri.parse('sms:'), mode: LaunchMode.externalApplication);
      }
    } else if (_has(c, ['alarm', 'alrm', 'clock', 'अलार्म'])) {
      await _reply('Clock / Alarm app khol raha hoon.');
      if (!await _launchInstalledApp(['clock', 'alarm'], pkgHints: ['deskclock', 'clock', 'alarm'])) {
        await launchUrl(Uri.parse('content://com.android.deskclock/alarm'), mode: LaunchMode.externalApplication);
      }
    } else if (_has(c, ['timer', 'timr', 'second', 'sec', 'minute', 'min', 'टाइमर'])) {
      final m = RegExp(r'(\d+)').firstMatch(c);
      int val = m != null ? int.parse(m.group(1)!) : 10;
      if (_has(c, ['min', 'मिनट'])) val *= 60;
      await _reply('$val second ka timer chalu kar diya hai!');
      _startTimer(val);
    } else if (_has(c, ['setting', 'सेट'])) {
      await _reply('Phone Settings khol raha hoon.');
      await _launchInstalledApp(['settings'], pkgHints: ['settings']);
    } else if (_has(c, ['map', 'rasta', 'मैप'])) {
      await _reply('Maps khol raha hoon.');
      if (!await _launchInstalledApp(['maps'], pkgHints: ['maps'])) {
        await launchUrl(Uri.parse('geo:0,0?q='), mode: LaunchMode.externalApplication);
      }
    } else if (_has(c, ['time', 'samay', 'baje', 'समय'])) {
      final now = TimeOfDay.now();
      await _reply('Abhi samay hai: ${now.hour}:${now.minute.toString().padLeft(2, '0')}');
    } else if (_has(c, ['date', 'tarikh', 'aaj', 'तारीख'])) {
      final d = DateTime.now();
      await _reply('Aaj ki tarikh hai: ${d.day}/${d.month}/${d.year}');
    } else {
      final cleanName = text.replaceAll(RegExp(r'\b(open|kholo|khol|app|chalu karo)\b', caseSensitive: false), '').trim().toLowerCase();
      if (cleanName.length >= 3 && await _launchInstalledApp([cleanName])) {
        await _reply('$text app khol raha hoon.');
      } else {
        await _reply('Kisi bhi app ka naam (Album, Calendar, Calculator, Camera, Settings) ya contact ka naam lekar call bol sakte hain.');
      }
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
                    hintText: _listening ? 'Sun raha hoon...' : 'App ka naam ya call command likhein...',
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
