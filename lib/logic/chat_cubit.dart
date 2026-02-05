import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/message_model.dart';
import 'chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  ChatCubit() : super(ChatInitial());

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<QuerySnapshot>? _messagesSubscription;

  void getMessages({required String receiverId}) {
    if (_auth.currentUser == null) {
      emit(ChatError('Not logged in'));
      return;
    }
    
    String senderId = _auth.currentUser!.uid;
    List<String> ids = [senderId, receiverId]..sort();
    String chatRoomId = ids.join('_');

    emit(ChatLoading());

    _messagesSubscription?.cancel();

 
    _messagesSubscription = _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots()
        .listen((snapshot) {
      List<MessageModel> messagesList = snapshot.docs
          .map((doc) {
            var data = doc.data();
            data['messageId'] = doc.id; 
            return MessageModel.fromJson(data);
          })
          .toList();
      emit(ChatMessagesLoaded(messagesList));
      
      _resetUnread(chatRoomId, senderId);
    }, onError: (error) {
      emit(ChatError('Error loading messages: ${error.toString()}'));
    });
  }

  Future<void> _resetUnread(String chatRoomId, String currentUid) async {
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

  Future<void> sendMessage({
    required String receiverId,
    required String messageText,
  }) async {
    if (messageText.trim().isEmpty) return;
    
    if (_auth.currentUser == null) {
      return;
    }
    
    String senderId = _auth.currentUser!.uid;
    List<String> ids = [senderId, receiverId]..sort();
    String chatRoomId = ids.join('_');

    MessageModel message = MessageModel(
      senderId: senderId,
      receiverId: receiverId,
      messageText: messageText.trim(),
      timestamp: DateTime.now().toUtc().toIso8601String(),
    );

    try {
      DocumentReference docRef = await _firestore
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .add(message.toMap());

      await docRef.update({'messageId': docRef.id});

      await _firestore.collection('chats').doc(chatRoomId).set({
        'participants': [senderId, receiverId],
        'lastMessage': {
          'text': messageText,
          'senderId': senderId,
          'timestamp': message.timestamp,
        },
        'lastTimestamp': FieldValue.serverTimestamp(),
        'unreadCounts': {
          receiverId: FieldValue.increment(1),
        },
      }, SetOptions(merge: true));
      
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  Future<void> reactToMessage({
    required String receiverId,
    required String messageId,
    required String emoji,
  }) async {
    try {
      String currentUserId = _auth.currentUser!.uid;
      List<String> ids = [currentUserId, receiverId]..sort();
      String chatRoomId = ids.join('_');

      await _firestore
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update({
            'reactions.$currentUserId': emoji,
          });
    } catch (e) {
      print('Error reacting to message: $e');
      rethrow;
    }
  }

  Future<void> removeReaction({
    required String receiverId,
    required String messageId,
  }) async {
    try {
      String currentUserId = _auth.currentUser!.uid;
      List<String> ids = [currentUserId, receiverId]..sort();
      String chatRoomId = ids.join('_');

      await _firestore
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update({
            'reactions.$currentUserId': FieldValue.delete(),
          });
    } catch (e) {
      print('Error removing reaction: $e');
      rethrow;
    }
  }

  @override
  Future<void> close() {
    _messagesSubscription?.cancel();
    return super.close();
  }
}