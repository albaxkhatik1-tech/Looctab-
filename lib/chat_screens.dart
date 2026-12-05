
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
