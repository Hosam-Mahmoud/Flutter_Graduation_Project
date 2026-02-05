import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../model/user_model.dart';
import 'user_state.dart';

class UserCubit extends Cubit<UserState> {
  UserCubit() : super(UserInitial());

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<QuerySnapshot>? _recentSubscription;
  StreamSubscription<QuerySnapshot>? _usersSubscription;

  void getRecentChats() {
    if (_auth.currentUser == null) {
      emit(UserError('Not logged in'));
      return;
    }

    emit(UserLoading());

    String currentUid = _auth.currentUser!.uid;

    _recentSubscription?.cancel();
    
    _recentSubscription = _firestore
        .collection('chats')
        .where('participants', arrayContains: currentUid)
        .snapshots()
        .listen((snapshot) async {
      List<RecentChat> recentChats = [];
      
      for (var doc in snapshot.docs) {
        var data = doc.data();
        String chatId = doc.id;
        List<String> participants = List<String>.from(data['participants'] ?? []);
        String otherUid = participants.firstWhere((id) => id != currentUid, orElse: () => '');

        if (otherUid.isEmpty) continue;

        try {
          var userDoc = await _firestore.collection('users').doc(otherUid).get();
          if (!userDoc.exists) continue;
          
          UserModel user = UserModel.fromJson(userDoc.data()!);
          
          Map<String, dynamic>? lastMsgMap = data['lastMessage'];
          String lastMsg = lastMsgMap?['text'] ?? 'Start a new conversation';
          
          dynamic timestamp = data['lastTimestamp'];
          String lastTime = _formatLastTime(timestamp);

          Map<String, dynamic>? unreadMap = data['unreadCounts'];
          int unread = (unreadMap?[currentUid] as num?)?.toInt() ?? 0;

          recentChats.add(RecentChat(
            user: user,
            lastMessage: lastMsg,
            lastTime: lastTime,
            unreadCount: unread,
            chatRoomId: chatId,
          ));
        } catch (e) {
          print('Error loading user $otherUid: $e');
        }
      }
      
      recentChats.sort((a, b) {
        try {
          if (a.lastTime == 'Yesterday' && b.lastTime != 'Yesterday') return 1;
          if (b.lastTime == 'Yesterday' && a.lastTime != 'Yesterday') return -1;
          return b.lastTime.compareTo(a.lastTime);
        } catch (e) {
          return 0;
        }
      });
      
      emit(RecentChatsLoaded(recentChats));
    }, onError: (error) {
      print('Error getting recent chats: $error');
      emit(UserError('Cannot load chats at the moment'));
    });
  }

  String _formatLastTime(dynamic timestamp) {
    if (timestamp == null) return '';
    
    try {
      DateTime date;
      if (timestamp is Timestamp) {
        date = timestamp.toDate().toLocal();
      } else if (timestamp is String) {
        date = DateTime.parse(timestamp).toLocal();
      } else {
        return '';
      }
      
      DateTime now = DateTime.now();
      DateTime today = DateTime(now.year, now.month, now.day);
      DateTime yesterday = today.subtract(const Duration(days: 1));
      DateTime dateOnly = DateTime(date.year, date.month, date.day);
      
      if (dateOnly == today) {
        return DateFormat('h:mm a').format(date);
      } else if (dateOnly == yesterday) {
        return 'Yesterday';
      } else if (now.difference(date).inDays < 7) {
        return DateFormat('EEEE').format(date);
      } else {
        return DateFormat('MMM d').format(date);
      }
    } catch (e) {
      return '';
    }
  }

  void getAllUsers() {
    emit(UserLoading());
    
    _firestore.collection('users').get().then((snapshot) {
      List<UserModel> usersList = snapshot.docs
          .map((doc) => UserModel.fromJson(doc.data()))
          .toList();
      emit(AllUsersLoaded(usersList));
    }).catchError((error) {
      emit(UserError('Error loading users: ${error.toString()}'));
    });
  }

  Future<void> resetUnread(String chatRoomId, String currentUid) async {
    try {
      await _firestore.collection('chats').doc(chatRoomId).update({
        'unreadCounts.$currentUid': 0,
      });
    } catch (e) {
      try {
        await _firestore.collection('chats').doc(chatRoomId).set({
          'unreadCounts': {currentUid: 0},
        }, SetOptions(merge: true));
      } catch (e2) {
        print('Error resetting unread: $e2');
      }
    }
  }

  @override
  Future<void> close() {
    _recentSubscription?.cancel();
    _usersSubscription?.cancel();
    return super.close();
  }
}