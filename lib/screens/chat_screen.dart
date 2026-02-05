import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../logic/chat_cubit.dart';
import '../logic/chat_state.dart';
import '../model/user_model.dart';
import '../model/message_model.dart';

class ChatScreen extends StatefulWidget {
  final UserModel receiverUser;

  const ChatScreen({super.key, required this.receiverUser});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  bool _showEmojiPicker = false;
  OverlayEntry? _reactionOverlay;

  @override
  void initState() {
    super.initState();
    BlocProvider.of<ChatCubit>(context).getMessages(receiverId: widget.receiverUser.uId);
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _removeReactionOverlay();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isNotEmpty) {
      BlocProvider.of<ChatCubit>(context).sendMessage(
        receiverId: widget.receiverUser.uId,
        messageText: text,
      );
      _messageController.clear();
      _scrollToBottom();
    }
  }

  void _showReactionMenu(BuildContext context, Offset position, MessageModel message) {
    _removeReactionOverlay();
    
    final List<String> emojis = ['❤️', '😂', '😮', '👍'];
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final currentReaction = message.reactions[currentUserId];

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final screenSize = MediaQuery.of(context).size;
    
    // حساب الموضع المناسب داخل حدود الشاشة
    double left = position.dx - 120;
    double top = position.dy - 100;
    
  
    if (left < 0) left = 8;
    if (left + 240 > screenSize.width) left = screenSize.width - 248;
    if (top < 0) top = 8;
    if (top + 100 > screenSize.height) top = screenSize.height - 108;

    _reactionOverlay = OverlayEntry(
      builder: (context) {
        return Positioned(
          left: left,
          top: top,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: emojis.map((emoji) {
                  final isCurrentReaction = currentReaction == emoji;
                  return GestureDetector(
                    onTap: () {
                      if (isCurrentReaction) {
                      
                        BlocProvider.of<ChatCubit>(context).removeReaction(
                          receiverId: widget.receiverUser.uId,
                          messageId: message.messageId!,
                        );
                      } else {
                      
                        BlocProvider.of<ChatCubit>(context).reactToMessage(
                          receiverId: widget.receiverUser.uId,
                          messageId: message.messageId!,
                          emoji: emoji,
                        );
                      }
                      _removeReactionOverlay();
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isCurrentReaction ? const Color(0xFF128C7E).withOpacity(0.1) : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        );
      },
    );
    
    Overlay.of(context).insert(_reactionOverlay!);
  }

  void _removeReactionOverlay() {
    if (_reactionOverlay != null) {
      _reactionOverlay!.remove();
      _reactionOverlay = null;
    }
  }

  String _formatMessageDate(String timestamp) {
    try {
      DateTime messageTime = DateTime.parse(timestamp).toLocal();
      DateTime now = DateTime.now();
      DateTime today = DateTime(now.year, now.month, now.day);
      DateTime yesterday = today.subtract(const Duration(days: 1));
      DateTime messageDate = DateTime(messageTime.year, messageTime.month, messageTime.day);
      
      if (messageDate == today) {
        return 'Today';
      } else if (messageDate == yesterday) {
        return 'Yesterday';
      } else if (now.difference(messageTime).inDays < 7) {
        return DateFormat('EEEE').format(messageTime);
      } else {
        return DateFormat('MMM d, yyyy').format(messageTime);
      }
    } catch (e) {
      return '';
    }
  }

  String _formatMessageTime(String timestamp) {
    try {
      DateTime messageTime = DateTime.parse(timestamp).toLocal();
      return DateFormat('h:mm a').format(messageTime);
    } catch (e) {
      return '';
    }
  }

  Widget _buildDateDivider(String dateText) {
    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            dateText,
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReactions(Map<String, String> reactions, bool isMe) {
    if (reactions.isEmpty) {
      return const SizedBox.shrink();
    }

   
   
    Map<String, List<String>> emojiUsers = {};
    reactions.forEach((userId, emoji) {
      if (!emojiUsers.containsKey(emoji)) {
        emojiUsers[emoji] = [];
      }
      emojiUsers[emoji]!.add(userId);
    });

   
   
    return Container(
      margin: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 2,
        alignment: WrapAlignment.end,
        children: emojiUsers.entries.map((entry) {
          final count = entry.value.length;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.key,
                  style: const TextStyle(fontSize: 12),
                ),
                if (count > 1)
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe) {
    final time = _formatMessageTime(message.timestamp);
    
    return GestureDetector(
      onLongPressStart: (details) {
        _showReactionMenu(context, details.globalPosition, message);
      },
      child: Container(
        margin: EdgeInsets.only(
          bottom: 8,
          left: isMe ? 60 : 16,
          right: isMe ? 16 : 60,
        ),
        child: Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe)
              const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFF128C7E),
                child: Icon(Icons.person, color: Colors.white, size: 18),
              ),
            Flexible(
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? const Color(0xFFDCF8C6) : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(4),
                        bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.messageText,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              time,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 4),
                            if (isMe) _buildMessageStatus(message.status),
                          ],
                        ),
                      ],
                    ),
                  ),
                 
                  if (message.reactions.isNotEmpty)
                    _buildReactions(message.reactions, isMe),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageStatus(MessageStatus status) {
    IconData icon;
    Color color;
    
    switch (status) {
      case MessageStatus.sent:
        icon = Icons.check;
        color = Colors.grey;
        break;
      case MessageStatus.delivered:
        icon = Icons.done_all;
        color = Colors.grey;
        break;
      case MessageStatus.read:
        icon = Icons.done_all;
        color = const Color(0xFF34B7F1);
        break;
    }
    
    return Icon(icon, size: 14, color: color);
  }

  Widget _buildEmojiPicker() {
    if (!_showEmojiPicker) return const SizedBox.shrink();

    final List<String> emojis = [
      '😀', '😂', '🥰', '😎', '🤔', '😴', '👍', '👎', '❤️', '🔥',
      '🎉', '🙏', '💯', '✨', '🎯', '💪', '👏', '🙌', '🤝', '🤗',
      '😊', '😍', '😘', '😭', '😡', '😱', '🤩', '😇', '🥺', '🤯',
      '😏', '😒', '🙄', '😬', '🤫', '🤥', '😌', '😔', '🤤', '😷'
    ];

    return Container(
      height: 250,
      color: Colors.white,
      child: GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: emojis.length,
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              _messageController.text += emojis[index];
              setState(() {});
            },
            child: Container(
              alignment: Alignment.center,
              child: Text(
                emojis[index],
                style: const TextStyle(fontSize: 24),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          widget.receiverUser.name,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF128C7E),
        centerTitle: false,
      ),
      body: SafeArea(
        child: GestureDetector(
          onTap: _removeReactionOverlay,
          child: Column(
            children: [
              Expanded(
                child: BlocConsumer<ChatCubit, ChatState>(
                  listener: (context, state) {
                    if (state is ChatMessagesLoaded) {
                   
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _scrollToBottom();
                      });
                    }
                  },
                  builder: (context, state) {
                    if (state is ChatMessagesLoaded) {
                      final messages = state.messages;
                      
                      if (messages.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundColor: const Color(0xFF128C7E).withOpacity(0.1),
                                child: const Icon(
                                  Icons.chat_bubble_outline,
                                  size: 50,
                                  color: Color(0xFF128C7E),
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'Start a new conversation',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Send a message to ${widget.receiverUser.name}',
                                style: const TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      
                      List<Widget> messageWidgets = [];
                      String currentDate = '';
                      
                      for (var message in messages) {
                        String messageDate = _formatMessageDate(message.timestamp);
                        
                      
                        if (messageDate != currentDate) {
                          currentDate = messageDate;
                          messageWidgets.add(_buildDateDivider(messageDate));
                        }
                        
                        final isMe = message.senderId == FirebaseAuth.instance.currentUser!.uid;
                        messageWidgets.add(_buildMessageBubble(message, isMe));
                      }
                      
                      return ListView.builder(
                        controller: _scrollController,
                        reverse: false, 
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                        itemCount: messageWidgets.length,
                        itemBuilder: (context, index) {
                          return messageWidgets[index];
                        },
                      );
                    } else if (state is ChatLoading) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF128C7E),
                        ),
                      );
                    } else if (state is ChatError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 60,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Text(
                                state.error,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                BlocProvider.of<ChatCubit>(context).getMessages(
                                  receiverId: widget.receiverUser.uId,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF128C7E),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    } else {
                      return const Center(
                        child: Text('No messages yet'),
                      );
                    }
                  },
                ),
              ),
              
              _buildEmojiPicker(),
              
              Container(
                padding: const EdgeInsets.all(8),
                color: Colors.white,
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _showEmojiPicker ? Icons.keyboard : Icons.emoji_emotions_outlined,
                        color: const Color(0xFF128C7E),
                      ),
                      onPressed: () {
                        setState(() {
                          _showEmojiPicker = !_showEmojiPicker;
                          if (!_showEmojiPicker) {
                            _focusNode.requestFocus();
                          } else {
                            _focusNode.unfocus();
                          }
                        });
                      },
                    ),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                focusNode: _focusNode,
                                decoration: const InputDecoration(
                                  hintText: 'Type a message...',
                                  border: InputBorder.none,
                                  hintStyle: TextStyle(color: Colors.grey),
                                ),
                                maxLines: 5,
                                minLines: 1,
                                onSubmitted: (value) => _sendMessage(),
                                onChanged: (value) {
                                  if (_showEmojiPicker) {
                                    setState(() {
                                      _showEmojiPicker = false;
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFF128C7E),
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}