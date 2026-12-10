import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:translator/translator.dart';
import 'firebase_service.dart';
import 'languages.dart';

class ChatLiveHelper {
  static final _db = FirebaseFirestore.instance;
  static final _tr = GoogleTranslator();
  static final Map<String, String> _cache = {};

  static String roomId(String friendId) {
    final ids = [LooctabFirebase.myUid, friendId]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  static Future<void> send(String friendId, String text, String lang) async {
    await _db.collection('chats').doc(roomId(friendId)).collection('messages').add({
      'sender': LooctabFirebase.myUid,
      'orig': text,
      'lang': lang,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  static StreamSubscription listen(String friendId, String myLang, bool autoTrans, Function(List<Map<String, dynamic>>) onUpdate) {
    return _db.collection('chats').doc(roomId(friendId)).collection('messages').orderBy('timestamp').snapshots().listen((snap) async {
      List<Map<String, dynamic>> list = [];
      final targetCode = kLangs[myLang] ?? 'en';
      for (var doc in snap.docs) {
        final d = doc.data();
        final me = d['sender'] == LooctabFirebase.myUid;
        final orig = (d['orig'] ?? '').toString();
        String trans = '';
        if (autoTrans && orig.isNotEmpty) {
          final key = '${targetCode}_$orig';
          if (_cache.containsKey(key)) {
            trans = _cache[key]!;
          } else {
            try {
              final res = await _tr.translate(orig, to: targetCode);
              if (res.text.trim().toLowerCase() != orig.trim().toLowerCase()) {
                trans = res.text;
              }
              _cache[key] = trans;
            } catch (_) {}
          }
        }
        list.add({'docId': doc.id, 'me': me, 'orig': orig, 'trans': trans, 'liked': false, 'img': null, 'vid': null});
      }
      onUpdate(list);
    });
  }

  static void showDeleteMenu(BuildContext ctx, String friendId, Map<String, dynamic> m, VoidCallback onLocalDelete) {
    showModalBottomSheet(context: ctx, builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      if (m['me'] == true && m['docId'] != null)
        ListTile(leading: const Icon(Icons.delete_forever, color: Colors.red), title: const Text('Delete for Everyone'), onTap: () async {
          Navigator.pop(ctx);
          await _db.collection('chats').doc(roomId(friendId)).collection('messages').doc(m['docId']).delete();
        }),
      ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Delete for Me'), onTap: () { Navigator.pop(ctx); onLocalDelete(); }),
    ])));
  }
}
