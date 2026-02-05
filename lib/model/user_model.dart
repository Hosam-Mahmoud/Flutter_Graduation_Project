class UserModel {
  final String uId;
  final String email;
  final String name;
  final String? profileImage;
  final String? phone;
  final String? bio;
  final bool isOnline;
  final String lastSeen;

  UserModel({
    required this.uId,
    required this.email,
    required this.name,
    this.profileImage,
    this.phone,
    this.bio,
    this.isOnline = false,
    this.lastSeen = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uId: json['uId'] as String? ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? '',
      profileImage: json['profileImage'] as String?,
      phone: json['phone'] as String?,
      bio: json['bio'] as String?,
      isOnline: json['isOnline'] as bool? ?? false,
      lastSeen: json['lastSeen'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uId': uId,
      'email': email,
      'name': name,
      'profileImage': profileImage,
      'phone': phone,
      'bio': bio,
      'isOnline': isOnline,
      'lastSeen': lastSeen,
    };
  }
}