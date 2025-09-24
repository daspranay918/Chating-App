import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';

class ChatPage extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final String otherUserImage;

  const ChatPage({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserImage,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final TextEditingController messageController = TextEditingController();
  late String chatId;
  final ImagePicker _picker = ImagePicker();
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    chatId = (currentUserId.hashCode <= widget.otherUserId.hashCode)
        ? "${currentUserId}_${widget.otherUserId}"
        : "${widget.otherUserId}_${currentUserId}";
    _setOnlineStatus(true);
  }

  @override
  void dispose() {
    _setOnlineStatus(false);
    _typingTimer?.cancel();
    super.dispose();
  }

  Future<void> _setOnlineStatus(bool status) async {
    try {
      await FirebaseFirestore.instance
          .collection("users")
          .doc(currentUserId)
          .update({"isOnline": status});
    } catch (_) {}
  }

  Future<void> _setTyping(bool isTyping) async {
    try {
      await FirebaseFirestore.instance
          .collection("users")
          .doc(currentUserId)
          .update({"isTyping_$chatId": isTyping});
    } catch (_) {}
  }

  void _onTyping(String text) {
    _setTyping(true);
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      _setTyping(false);
    });
  }

  Future<void> _sendMessage({String text = "", File? imageFile}) async {
    if (text.isEmpty && imageFile == null) return;

    String imageString = "";
    if (imageFile != null) {
      final bytes = await imageFile.readAsBytes();
      imageString = base64Encode(bytes);
    }

    await FirebaseFirestore.instance
        .collection("chats")
        .doc(chatId)
        .collection("messages")
        .add({
      "senderId": currentUserId,
      "text": text,
      "image": imageString,
      "timestamp": FieldValue.serverTimestamp(),
    });

    messageController.clear();
    _setTyping(false);
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (pickedFile != null) {
      File imageFile = File(pickedFile.path);
      await _sendMessage(imageFile: imageFile);
    }
  }

  Future<void> _deleteChat() async {
    // Delete all messages in this chat
    final chatCollection = FirebaseFirestore.instance
        .collection("chats")
        .doc(chatId)
        .collection("messages");

    final messages = await chatCollection.get();
    for (var msg in messages.docs) {
      await msg.reference.delete();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Chat deleted")),
    );

    Navigator.pop(context); // go back to chat list
  }

  Widget _buildMessage(Map<String, dynamic> msg) {
    final isMe = msg['senderId'] == currentUserId;
    final textString = msg['text'] ?? "";
    final imageString = msg['image'] ?? "";

    Widget messageContent;
    if (imageString != "" && textString != "") {
      messageContent = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: 200,
              maxWidth: MediaQuery.of(context).size.width * 0.9,
            ),
            child: Image.memory(base64Decode(imageString), fit: BoxFit.cover),
          ),
          const SizedBox(height: 5),
          Text(textString,
              style: TextStyle(color: isMe ? Colors.white : Colors.black)),
        ],
      );
    } else if (imageString != "") {
      messageContent = ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: 200,
          maxWidth: MediaQuery.of(context).size.width * 0.9,
        ),
        child: Image.memory(base64Decode(imageString), fit: BoxFit.cover),
      );
    } else {
      messageContent = Text(textString,
          style: TextStyle(color: isMe ? Colors.white : Colors.black));
    }

    String time = "";
    if (msg['timestamp'] != null) {
      final dt = DateTime.fromMillisecondsSinceEpoch(
              msg['timestamp'].millisecondsSinceEpoch)
          .toLocal();
      time =
          "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isMe ? Colors.blue : Colors.grey[300],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: isMe ? const Radius.circular(12) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            messageContent,
            const SizedBox(height: 3),
            Text(time,
                style: TextStyle(
                    fontSize: 10,
                    color: isMe ? Colors.white70 : Colors.black54)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection("users")
            .doc(widget.otherUserId)
            .snapshots(),
        builder: (context, snapshotUser) {
          String statusText = "";
          if (snapshotUser.hasData && snapshotUser.data != null) {
            final userData = snapshotUser.data!;
            if ((userData['isTyping_$chatId'] ?? false) == true) {
              statusText = "Typing...";
            } else if ((userData['isOnline'] ?? false) == true) {
              statusText = "Online";
            }
          }

          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  widget.otherUserImage != ""
                      ? CircleAvatar(
                          backgroundImage:
                              MemoryImage(base64Decode(widget.otherUserImage)),
                        )
                      : const CircleAvatar(child: Icon(Icons.person)),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.otherUserName),
                      Text(
                        statusText,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == "delete") {
                      _deleteChat();
                    }
                  },
                  itemBuilder: (BuildContext context) {
                    return [
                      const PopupMenuItem<String>(
                        value: "delete",
                        child: Text("Delete Chat"),
                      ),
                    ];
                  },
                ),
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("chats")
                        .doc(chatId)
                        .collection("messages")
                        .orderBy("timestamp", descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      final messages = snapshot.data!.docs;
                      return ListView.builder(
                        reverse: true, // start from bottom
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          return _buildMessage(
                              msg.data() as Map<String, dynamic>);
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.image),
                        onPressed: _pickImage,
                        color: Colors.blue,
                      ),
                      Expanded(
                        child: TextField(
                          controller: messageController,
                          onChanged: _onTyping,
                          decoration: InputDecoration(
                            hintText: "Type a message",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: () => _sendMessage(
                            text: messageController.text.trim()),
                        color: Colors.blue,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        });
  }
}
