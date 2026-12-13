import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

StreamSubscription? listenRealUsers(Function(List<Map<String, String>>) onUpdate) {
  return LooctabFirebase.getAllUsers().listen((QuerySnapshot snap) {
    final List<Map<String, String>> realUsers = [];
    for (var doc in snap.docs) {
      final d = doc.data() as Map<String, dynamic>;
      final uid = (d['uid'] ?? doc.id).toString().trim();
      if (uid.isNotEmpty && uid != LooctabFirebase.myUid) {
        final email = (d['email'] ?? '').toString();
        final fallbackHandle = email.contains('@') ? '@${email.split('@')[0]}' : '@user';
        realUsers.add({
          'uid': uid,
          'name': (d['name'] ?? 'User').toString(),
          'id': (d['handle'] ?? fallbackHandle).toString(),
          'email': email,
          'lang': (d['lang'] ?? 'English (US/Canada)').toString(),
          'msg': 'Tap to chat live...',
          'story': 'Online',
          'online': (d['online'] == true).toString(),
        });
      }
    }
    onUpdate(realUsers);
  });
}
