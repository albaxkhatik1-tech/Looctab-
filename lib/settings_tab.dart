import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'languages.dart';
import 'firebase_service.dart';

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
    return StreamBuilder<DocumentSnapshot>(
      stream: LooctabFirebase.myUid.isNotEmpty ? LooctabFirebase.userStream(LooctabFirebase.myUid) : null,
      builder: (context, snap) {
        final data = snap.data?.data() as Map<String, dynamic>?;
        final followersCount = (data?['followers'] as List?)?.length ?? 0;
        final followingCount = (data?['following'] as List?)?.length ?? 0;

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
                      child: widget.photoPath == null ? Text(widget.userName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)) : null,
                    ),
                    const Positioned(bottom: 0, right: 0, child: CircleAvatar(radius: 12, backgroundColor: kDark, child: Icon(Icons.camera_alt, size: 13, color: Colors.white))),
                  ]),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    const Column(children: [Text('0', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Text('posts', style: TextStyle(color: kMuted, fontSize: 12))]),
                    Column(children: [Text('$followersCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const Text('followers', style: TextStyle(color: kMuted, fontSize: 12))]),
                    Column(children: [Text('$followingCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const Text('following', style: TextStyle(color: kMuted, fontSize: 12))]),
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
                  SwitchListTile(secondary: const Icon(Icons.g_mobiledata, color: Colors.red, size: 30), title: const Text('Google Account'), value: _google, onChanged: (v) => setState(() => _google = v)),
                  const Divider(height: 1),
                  SwitchListTile(secondary: const Icon(Icons.business_center, color: Colors.blue), title: const Text('LinkedIn Account'), value: _linkedin, onChanged: (v) => setState(() => _linkedin = v)),
                  const Divider(height: 1),
                  SwitchListTile(secondary: const Icon(Icons.email_outlined, color: kBubbleMe), title: const Text('Email ID Login'), value: _email, onChanged: (v) => setState(() => _email = v)),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }
}
