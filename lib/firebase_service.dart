import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
      await _saveUser(cred.user!, name);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  static Future<Map<String, String>?> signInWithGoogle() async {
    try {
      final gUser = await GoogleSignIn().signIn();
      if (gUser == null) return null;
      final gAuth = await gUser.authentication;
      final cred = GoogleAuthProvider.credential(accessToken: gAuth.accessToken, idToken: gAuth.idToken);
      final userCred = await _auth.signInWithCredential(cred);
      final u = userCred.user!;
      final name = u.displayName ?? gUser.displayName ?? 'Looctab User';
      final email = u.email ?? gUser.email;
      await _saveUser(u, name);
      return {'name': name, 'email': email};
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveUser(User u, String name) async {
    final email = u.email ?? 'user@looctab.com';
    final handle = '@${email.split('@')[0].toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    await _db.collection('users').doc(u.uid).set({
      'uid': u.uid,
      'name': name.isEmpty ? 'Looctab User' : name,
      'handle': handle,
      'email': email,
      'online': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> toggleFollow(String targetUid, bool isFollowing) async {
    if (myUid.isEmpty || targetUid.isEmpty || myUid == targetUid) return;
    final myRef = _db.collection('users').doc(myUid);
    final targetRef = _db.collection('users').doc(targetUid);
    if (isFollowing) {
      await myRef.update({'following': FieldValue.arrayRemove([targetUid])});
      await targetRef.update({'followers': FieldValue.arrayRemove([myUid])});
    } else {
      await myRef.set({'following': FieldValue.arrayUnion([targetUid])}, SetOptions(merge: true));
      await targetRef.set({'followers': FieldValue.arrayUnion([myUid])}, SetOptions(merge: true));
    }
  }

  static Stream<DocumentSnapshot> userStream(String uid) => _db.collection('users').doc(uid).snapshots();
  static Stream<QuerySnapshot> getAllUsers() => _db.collection('users').snapshots();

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
    return _db.collection('chats').doc(chatId).collection('messages').orderBy('timestamp', descending: false).snapshots();
  }

  static Future<void> uploadLiveStory(String filePath, String myName) async {
    if (myUid.isEmpty) return;
    final bytes = await File(filePath).readAsBytes();
    final b64 = base64Encode(bytes);
    await _db.collection('stories').doc(myUid).set({
      'uid': myUid,
      'name': myName,
      'imageBase64': b64,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final oldViews = await _db.collection('stories').doc(myUid).collection('views').get();
    for (var d in oldViews.docs) {
      await d.reference.delete();
    }
  }

  static Future<void> markStorySeen(String ownerUid, String viewerName, {bool liked = false}) async {
    if (myUid.isEmpty || ownerUid.isEmpty || myUid == ownerUid) return;
    final now = TimeOfDay.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await _db.collection('stories').doc(ownerUid).collection('views').doc(myUid).set({
      'viewerUid': myUid,
      'viewerName': viewerName,
      'time': timeStr,
      'liked': liked,
    }, SetOptions(merge: true));
  }

  static Stream<QuerySnapshot> getAllStories() => _db.collection('stories').snapshots();

  static Stream<QuerySnapshot> getStoryViews(String ownerUid) =>
      _db.collection('stories').doc(ownerUid).collection('views').snapshots();
}
