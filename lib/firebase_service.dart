import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LooctabFirebase {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static String get myUid => _auth.currentUser?.uid ?? '';
  static String get myEmail => _auth.currentUser?.email ?? '';

  static Future<String?> loginOrRegister(String email, String password, String name) async {
    try {
      UserCredential cred;
      try {
        cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password.trim());
      } catch (_) {
        cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password.trim());
      }
      final uid = cred.user!.uid;
      final handle = '@${email.split('@')[0].toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': name.isEmpty ? handle : name,
        'handle': handle,
        'email': email.trim(),
        'online': true,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  static Stream<QuerySnapshot> getAllUsers() {
    return _db.collection('users').snapshots();
  }

  static String getChatId(String peerUid) {
    final ids = [myUid, peerUid]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  static Future<void> sendMessage(String peerUid, String text, String lang) async {
    if (text.trim().isEmpty || myUid.isEmpty) return;
    final chatId = getChatId(peerUid);
    await _db.collection('chats').doc(chatId).collection('messages').add({
      'senderId': myUid,
      'text': text.trim(),
      'lang': lang,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  static Stream<QuerySnapshot> getMessages(String peerUid) {
    final chatId = getChatId(peerUid);
    return _db.collection('chats').doc(chatId).collection('messages')
        .orderBy('timestamp', descending: false).snapshots();
  }
}
