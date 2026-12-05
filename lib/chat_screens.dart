import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:translator/translator.dart';
import 'languages.dart';

class ChatRoom extends StatefulWidget {
  final String friendName, friendLang;
  const ChatRoom({super.key, required this.friendName, required this.friendLang});
  @override
  State<ChatRoom> createState() => _ChatRoomState();
}

class _ChatRoomState extends State<ChatRoom> {
  final _ctrl = TextEditingController();
  final _trans = GoogleTranslator();
  late String _targetLang;
  final List<Map<String, dynamic>> _msgs = [
    {'me': false, 'orig': 'Hello! Welcome to Looctab.', 'trans': 'नमस्ते! Looctab में आपका स्वागत है।', 'lang': 'Hindi'}
  ];

  @override
  void initState() {
    super.initState();
    _targetLang = widget.friendLang;
  }

  Future<void> _send() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    _ctrl.clear();
    setState(() => _msgs.add({'me': true, 'orig': t, 'trans': 'Translating...', 'lang': _targetLang.split(' ').first}));
    final idx = _msgs.length - 1;
    try {
      final res = await _trans.translate(t, to: kLangs[_targetLang] ?? 'en');
      setState(() => _msgs[idx]['trans'] = res.text);
    } catch (_) {
      setState(() => _msgs[idx]['trans'] = 'Check internet');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.friendName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('${_targetLang.split(' ').first} · Live translation chat', style: const TextStyle(fontSize: 12, color: kMuted)),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12)),
            child: DropdownButton<String>(
              value: _targetLang,
              isExpanded: true,
              underline: const SizedBox(),
              items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text('Translate to: $l'))).toList(),
              onChanged: (v) => setState(() => _targetLang = v!),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final m = _msgs[i];
                return Align(
                  alignment: m['me'] ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                    decoration: BoxDecoration(color: m['me'] ? kBubbleMe : kCard, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m['orig'], style: const TextStyle(fontSize: 15)),
                        const Divider(height: 14),
                        Text(m['trans'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(m['lang'], style: const TextStyle(fontSize: 11, color: kMuted)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: InputDecoration(hintText: 'Write a message to translate...', filled: true, fillColor: kCard, border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none)),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(radius: 24, backgroundColor: kRed, child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _send)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DirectTranslateTab extends StatefulWidget {
  final String fromLang;
  const DirectTranslateTab({super.key, required this.fromLang});
  @override
  State<DirectTranslateTab> createState() => _DirectTranslateTabState();
}

class _DirectTranslateTabState extends State<DirectTranslateTab> {
  final _ctrl = TextEditingController();
  final _trans = GoogleTranslator();
  String _to = 'English (US/Canada)';
  String _out = '';
  final List<Map<String, String>> _history = [];

  Future<void> _run() async {
    if (_ctrl.text.trim().isEmpty) return;
    final res = await _trans.translate(_ctrl.text.trim(), to: kLangs[_to] ?? 'en');
    setState(() {
      _out = res.text;
      _history.insert(0, {'orig': _ctrl.text.trim(), 'trans': res.text, 'to': _to});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBg, title: const Text('Translate', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14)),
              child: DropdownButton<String>(
                value: _to,
                isExpanded: true,
                underline: const SizedBox(),
                items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text('Translate to: $l'))).toList(),
                onChanged: (v) => setState(() => _to = v!),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: _ctrl, maxLines: 3, decoration: const InputDecoration(hintText: 'Type a message to translate...', border: InputBorder.none)),
                  const Divider(),
                  Text(_out.isEmpty ? 'Translation will appear here...' : _out, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _out.isEmpty ? kMuted : kRed)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _run,
                icon: const Icon(Icons.translate),
                label: const Text('Translate', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Recent translations', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._history.map((h) => Card(
                  color: kCard,
                  elevation: 0,
                  child: ListTile(
                    title: Text(h['orig']!, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(h['trans']!, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy, size: 18),
                      onPressed: () => Clipboard.setData(ClipboardData(text: '${h['orig']}\n${h['trans']}')),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
