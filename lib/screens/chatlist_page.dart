import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'chat_page.dart';
import 'settings_page.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({Key? key}) : super(key: key);

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final TextEditingController searchController = TextEditingController();

  /// Stream to get the logged-in user's existing chat list (array of user IDs)
  Stream<List<String>> _chatListStream() {
    return FirebaseFirestore.instance
        .collection("users")
        .doc(currentUserId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return [];
      final data = doc.data() as Map<String, dynamic>;
      final list = (data['chatList'] ?? []) as List<dynamic>;
      return list.map((e) => e.toString()).toList();
    });
  }

  /// Search stream (avoid returning all users when query empty)
  Stream<QuerySnapshot> _searchUsersStream(String query) {
    if (query.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection("users")
        .where("email", isGreaterThanOrEqualTo: query)
        .where("email", isLessThanOrEqualTo: "$query\uf8ff")
        .snapshots();
  }

  Widget _buildAvatar(String? profileImage) {
    final p = (profileImage ?? "").toString();
    if (p.trim().isEmpty) return const CircleAvatar(child: Icon(Icons.person));
    try {
      final bytes = base64Decode(p);
      return CircleAvatar(backgroundImage: MemoryImage(bytes));
    } catch (_) {
      return const CircleAvatar(child: Icon(Icons.person));
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchText = searchController.text.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Chats"),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: "Search by email",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),

          // If searching -> show search results
          if (searchText.isNotEmpty)
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _searchUsersStream(searchText),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text("No users found"));
                  }

                  final users = snapshot.data!.docs.where((d) => d.id != currentUserId).toList();
                  if (users.isEmpty) return const Center(child: Text("No users found"));

                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final userDoc = users[index];
                      final data = userDoc.data() as Map<String, dynamic>? ?? {};

                      // Support multiple field names just in case
                      final profileImage = (data['profileImage'] ?? data['profile_image'] ?? "") as String;
                      final name = (data['name'] ?? data['email'] ?? "Unknown") as String;
                      final desc = (data['description'] ?? "") as String;

                      return ListTile(
                        leading: _buildAvatar(profileImage),
                        title: Text(name),
                        subtitle: Text(desc.isNotEmpty ? desc : "Hey there! I'm using ChatApp."),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatPage(
                                otherUserId: userDoc.id,
                                otherUserName: name,
                                otherUserImage: profileImage,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            )
          else
            // Not searching -> show persistent chat list (users in user's chatList)
            Expanded(
              child: StreamBuilder<List<String>>(
                stream: _chatListStream(),
                builder: (context, chatListSnap) {
                  if (chatListSnap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final chatList = chatListSnap.data ?? [];

                  if (chatList.isEmpty) {
                    return const Center(child: Text("No chats yet"));
                  }

                  // Query users by ids in chatList (use dummy to avoid empty whereIn)
                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("users")
                        .where(FieldPath.documentId, whereIn: chatList.isEmpty ? ["dummy"] : chatList)
                        .snapshots(),
                    builder: (context, usersSnap) {
                      if (!usersSnap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final users = usersSnap.data!.docs;
                      if (users.isEmpty) return const Center(child: Text("No chats found"));

                      return ListView.builder(
                        itemCount: users.length,
                        itemBuilder: (context, idx) {
                          final userDoc = users[idx];
                          final data = userDoc.data() as Map<String, dynamic>? ?? {};

                          final userId = userDoc.id;
                          final profileImage = (data['profileImage'] ?? data['profile_image'] ?? "") as String;
                          final name = (data['name'] ?? data['email'] ?? "Unknown") as String;
                          final desc = (data['description'] ?? "") as String;

                          return ListTile(
                            leading: _buildAvatar(profileImage),
                            title: Text(name),
                            subtitle: Text(desc.isNotEmpty ? desc : "Hey there! I'm using ChatApp."),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatPage(
                                    otherUserId: userId,
                                    otherUserName: name,
                                    otherUserImage: profileImage,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
