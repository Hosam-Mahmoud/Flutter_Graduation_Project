import '../model/user_model.dart';

abstract class UserState {}

class UserInitial extends UserState {}

class UserLoading extends UserState {}

class AllUsersLoaded extends UserState {
  final List<UserModel> users;
  AllUsersLoaded(this.users);
}

class RecentChatsLoaded extends UserState {
  final List<RecentChat> recentChats;
  RecentChatsLoaded(this.recentChats);
}

class UserError extends UserState {
  final String error;
  UserError(this.error);
}

class RecentChat {
  final UserModel user;
  final String lastMessage;
  final String lastTime;
  final int unreadCount;
  final String chatRoomId;

  RecentChat({
    required this.user,
    required this.lastMessage,
    required this.lastTime,
    required this.unreadCount,
    required this.chatRoomId,
  });
}