import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
    final liveUser = FirebaseAuth.instance.currentUser;
    final realEmail = (liveUser?.email != null && liveUser!.email!.isNotEmpty)
        ? liveUser.email!
        : (LooctabFirebase.myEmail.isNotEmpty ? LooctabFirebase.myEmail : widget.userEmail);

    return StreamBuilder<DocumentSnapshot>(
      stream: LooctabFirebase.myUid.isNotEmpty ? LooctabFirebase.userStream(LooctabFirebase.myUid) : null,
      builder: (context, snap) {
        final data = snap.data?.data() as Map<String, dynamic>?;
        final followersCount = (data?['followers'] as List?)?.length ?? 0;
        final followingCount = (data?['following'] as List?)?.length ?? 0;
        final dbName = (data?['name'] ?? '').toString();
        final realName = dbName.isNotEmpty
            ? dbName
            : ((liveUser?.displayName ?? '').isNotEmpty ? liveUser!.displayName! : widget.userName);

        return Scaffold(
          backgroundColor: kBg,
          appBar: AppBar(
            backgroundColor: kBg,
            elevation: 0,
            title: Text(realName, style: const TextStyle(fontWeight: FontWeight.bold, color: kDark)),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: widget.onPickPhoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: kBubbleMe,
                          backgroundImage: widget.photoPath != null ? FileImage(File(widget.photoPath!)) : null,
                          child: widget.photoPath == null ? Text(realName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)) : null,
                        ),
                        const Positioned(bottom: 0, right: 0, child: CircleAvatar(radius: 12, backgroundColor: kDark, child: Icon(Icons.camera_alt, size: 13, color: Colors.white))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(children: const [Text('0', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Text('posts', style: TextStyle(color: kMuted, fontSize: 12))]),
                        Column(children: [Text('$followersCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const Text('followers', style: TextStyle(color: kMuted, fontSize: 12))]),
                        Column(children: [Text('$followingCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const Text('following', style: TextStyle(color: kMuted, fontSize: 12))]),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(realName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(realEmail, style: const TextStyle(color: kMuted)),
              const SizedBox(height: 16),
              const Text('Connected Accounts (ID Options)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Card(
                color: kCard,
                elevation: 0,
                child: Column(
                  children: [
                    SwitchListTile(secondary: const Icon(Icons.g_mobiledata, color: Colors.red, size: 30), title: const Text('Google Account'), subtitle: Text(realEmail, style: const TextStyle(fontSize: 12)), value: _google, activeColor: kBubbleMe, onChanged: (v) => setState(() => _google = v)),
                    SwitchListTile(secondary: const Icon(Icons.work, color: Colors.blue), title: const Text('LinkedIn Account'), value: _linkedin, activeColor: kBubbleMe, onChanged: (v) => setState(() => _linkedin = v)),
                    SwitchListTile(secondary: const Icon(Icons.email_outlined, color: kRed), title: const Text('Email ID Login'), subtitle: Text(realEmail, style: const TextStyle(fontSize: 12)), value: _email, activeColor: kBubbleMe, onChanged: (v) => setState(() => _email = v)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('Default Chat Language (105+)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14)),
                child: DropdownButton<String>(
                  value: kLangs.containsKey(widget.myLang) ? widget.myLang : kLangs.keys.first,
                  isExpanded: true,
                  underline: const SizedBox(),
                  items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                  onChanged: (v) { if (v != null) widget.onLangChange(v); },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
