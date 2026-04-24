import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firestore_service.dart';
import 'realtime_db_service.dart';

class FcmService {
  FcmService._();

  static final FcmService instance = FcmService._();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> initialize(GlobalKey<ScaffoldMessengerState> messengerKey) async {
    if (kIsWeb) return;

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final token = await _messaging.getToken();
    await _persistToken(token);

    FirebaseMessaging.instance.onTokenRefresh.listen(_persistToken);

    FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'New alert';
      final body = message.notification?.body ?? '';
      messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('$title\n$body')),
      );
    });
  }

  Future<void> syncCurrentUserToken() async {
    if (kIsWeb) return;
    final token = await _messaging.getToken();
    await _persistToken(token);
  }

  Future<void> _persistToken(String? token) async {
    if (token == null || token.isEmpty) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirestoreService.instance.updateStaffFcmToken(uid: uid, token: token);
    await RealtimeDbService.instance.updateStaffToken(uid: uid, token: token);
  }
}
