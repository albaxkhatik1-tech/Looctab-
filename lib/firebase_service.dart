import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LooctabFirebase {
  static final _auth = FirebaseAuth.instance;
  static final db = FirebaseFirestore.instance;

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
    await db.collection('users').doc(u.uid).set({
      'uid': u.uid,
      'name': name.isEmpty ? 'Looctab User' : name,
      'handle': handle,
      'email': email,
      'online': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> deleteUserByUid(String targetUid) async {
    if (targetUid.isEmpty) return;
    await db.collection('users').doc(targetUid).delete();
  }

  static Future<void> toggleFollow(String targetUid, bool isFollowing) async {
    if (myUid.isEmpty || targetUid.isEmpty || myUid == targetUid) return;
    final myRef = db.collection('users').doc(myUid);
    final targetRef = db.collection('users').doc(targetUid);
    if (isFollowing) {
      await myRef.update({'following': FieldValue.arrayRemove([targetUid])});
      await targetRef.update({'followers': FieldValue.arrayRemove([myUid])});
    } else {
      await myRef.set({'following': FieldValue.arrayUnion([targetUid])}, SetOptions(merge: true));
      await targetRef.set({'followers': FieldValue.arrayUnion([myUid])}, SetOptions(merge: true));
    }
  }

  static Stream<DocumentSnapshot> userStream(String uid) => db.collection('users').doc(uid).snapshots();
  static Stream<QuerySnapshot> getAllUsers() => db.collection('users').snapshots();

  static String getChatId(String peerUid) {
    final ids = [myUid, peerUid]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  static Future<void> sendMessage(String peerUid, String text, String lang) async {
    if (text.trim().isEmpty || myUid.isEmpty) return;
    final chatId = getChatId(peerUid);
    await db.collection('chats').doc(chatId).collection('messages').add({
      'senderId': myUid,
      'text': text.trim(),
      'lang': lang,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  static Stream<QuerySnapshot> getMessages(String peerUid) {
    final chatId = getChatId(peerUid);
    return db.collection('chats').doc(chatId).collection('messages').orderBy('timestamp', descending: false).snapshots();
  }

  static Future<bool> uploadLiveStory(String filePath, String myName, {bool isVideo = false}) async {
    if (myUid.isEmpty) return false;
    final file = File(filePath);
    if (await file.length() > 750000) return false;
    final bytes = await file.readAsBytes();
    final b64 = base64Encode(bytes);
    await db.collection('stories').doc(myUid).set({
      'uid': myUid,
      'name': myName,
      'imageBase64': isVideo ? '' : b64,
      'videoBase64': isVideo ? b64 : '',
      'isVideo': isVideo,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final oldViews = await db.collection('stories').doc(myUid).collection('views').get();
    for (var d in oldViews.docs) {
      await d.reference.delete();
    }
    return true;
  }

  static Future<void> deleteMyStory() async {
    if (myUid.isEmpty) return;
    await db.collection('stories').doc(myUid).delete();
  }

  static Future<void> markStorySeen(String ownerUid, String viewerName, {bool liked = false}) async {
    if (myUid.isEmpty || ownerUid.isEmpty || myUid == ownerUid) return;
    final now = TimeOfDay.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await db.collection('stories').doc(ownerUid).collection('views').doc(myUid).set({
      'viewerUid': myUid,
      'viewerName': viewerName,
      'time': timeStr,
      'liked': liked,
    }, SetOptions(merge: true));
  }

  static Stream<QuerySnapshot> getAllStories() => db.collection('stories').snapshots();
  static Stream<QuerySnapshot> getStoryViews(String ownerUid) => db.collection('stories').doc(ownerUid).collection('views').snapshots();

  static Future<bool> createPost(String myName, String caption, {String? imagePath}) async {
    if (myUid.isEmpty) return false;
    String b64 = '';
    if (imagePath != null && imagePath.isNotEmpty) {
      final f = File(imagePath);
      if (await f.length() > 750000) return false;
      b64 = base64Encode(await f.readAsBytes());
    }
    if (caption.trim().isEmpty && b64.isEmpty) return false;
    await db.collection('posts').add({
      'uid': myUid,
      'name': myName,
      'caption': caption.trim(),
      'imageBase64': b64,
      'likes': [],
      'createdAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  static Future<void> togglePostLike(String postId, bool isLiked) async {
    if (myUid.isEmpty) return;
    await db.collection('posts').doc(postId).update({
      'likes': isLiked ? FieldValue.arrayRemove([myUid]) : FieldValue.arrayUnion([myUid]),
    });
  }

  static Future<void> addComment(String postId, String myName, String text) async {
    if (myUid.isEmpty || text.trim().isEmpty) return;
    await db.collection('posts').doc(postId).collection('comments').add({
      'uid': myUid,
      'name': myName,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deletePost(String postId) async {
    await db.collection('posts').doc(postId).delete();
  }

  static Stream<QuerySnapshot> getPosts() => db.collection('posts').orderBy('createdAt', descending: true).snapshots();
  static Stream<QuerySnapshot> getComments(String postId) => db.collection('posts').doc(postId).collection('comments').orderBy('createdAt', descending: false).snapshots();
}
