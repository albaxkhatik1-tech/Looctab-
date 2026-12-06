import 'dart:io';
import 'package:flutter/material.dart';
import 'languages.dart';

class SettingsTab extends StatefulWidget {
  final String userName, userEmail, myLang;
  final String? photoPath;
  final VoidCallback onPickPhoto;
  final Function(String) onLangChange;

  const SettingsTab({
    super.key,
    required this.userName,
    required this.userEmail,
    required this.myLang,
    required this.photoPath,
    required this.onPickPhoto,
    required this.onLangChange,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool _google = true, _linkedin = false, _email = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, elevation: 0, title: Text(widget.userName, style: const TextStyle(fontWeight: FontWeight.bold, color: kDark))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            GestureDetector(
              onTap: widget.onPickPhoto,
              child: Stack(children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: kBubbleMe,
                  backgroundImage: widget.photoPath != null ? FileImage(File(widget.photoPath!)) : null,
                  child: widget.photoPath == null ? Text(widget.userName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 26)) : null,
                ),
                const Positioned(bottom: 0, right: 0, child: CircleAvatar(radius: 12, backgroundColor: kDark, child: Icon(Icons.add, size: 15, color: Colors.white))),
              ]),
            ),
            const SizedBox(width: 24),
            const Expanded(
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                Column(children: [Text('0', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Text('posts')]),
                Column(children: [Text('128', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Text('followers')]),
                Column(children: [Text('94', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Text('following')]),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Text(widget.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          Text(widget.userEmail, style: const TextStyle(color: kMuted)),
          const SizedBox(height: 16),
          const Text('Connected Accounts (ID Options)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Card(
            color: kCard,
            elevation: 0,
            child: Column(children: [
              SwitchListTile(secondary: const Icon(Icons.g_mobiledata, color: Colors.red, size: 30), title: const Text('Google Account'), subtitle: Text(_google ? widget.userEmail : 'Not connected'), value: _google, onChanged: (v) => setState(() => _google = v)),
              const Divider(height: 1),
              SwitchListTile(secondary: const Icon(Icons.business_center, color: Colors.blue), title: const Text('LinkedIn ID'), subtitle: Text(_linkedin ? 'Connected' : 'Tap to connect'), value: _linkedin, onChanged: (v) => setState(() => _linkedin = v)),
              const Divider(height: 1),
              SwitchListTile(secondary: const Icon(Icons.email_outlined, color: kBubbleMe), title: const Text('Email ID'), subtitle: Text(_email ? widget.userEmail : 'Not connected'), value: _email, onChanged: (v) => setState(() => _email = v)),
            ]),
          ),
          const SizedBox(height: 16),
          const Text('Primary Language (105+ Languages)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: widget.myLang,
            decoration: InputDecoration(filled: true, fillColor: kCard, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
            items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
            onChanged: (v) => widget.onLangChange(v!),
          ),
        ],
      ),
    );
  }
}
