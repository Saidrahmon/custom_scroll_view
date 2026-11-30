import 'package:custom_listview/models/chat.dart';
import 'package:custom_listview/repositories/ChatRepo.dart' show ChatRepository;
import 'package:flutter/material.dart';

import 'chat.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.repository});

  final ChatRepository repository;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late Future<List<Chat>> chats;

  @override
  void initState() {
    super.initState();

    chats = widget.repository.getChats();
  }

  void _reloadChats() {
    setState(() {
      chats = widget.repository.getChats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Userlar')),
      body: FutureBuilder<List<Chat>>(
        future: chats,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Userlarni yuklashda xato'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final chats = snapshot.data!;

          return ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final user = chats[index];

              return ListTile(
                title: Text(user.title),
                subtitle: Text(user.lastMessage?.text ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: user.unreadCount > 0 ? Badge(label: Text('${user.unreadCount}')) : null,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(chat: user, repository: widget.repository),
                    ),
                  );

                  if (!mounted) return;
                  _reloadChats();
                },
              );
            },
          );
        },
      ),
    );
  }
}
