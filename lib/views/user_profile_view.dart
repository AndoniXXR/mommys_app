import 'package:flutter/material.dart';
import '../services/api_service.dart';

class UserProfileView extends StatelessWidget {
  final String username;

  const UserProfileView({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(username),
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: ApiService().fetchUserInfo(username),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('User not found'));
          }

          final user = snapshot.data!;
          // Filter out sensitive info if any (though API usually doesn't return api_key unless it's "me")
          // We will just display everything nicely.

          return ListView(
            padding: const EdgeInsets.all(16),
            children: user.entries.where((e) {
              // Basic filtering of potentially sensitive or useless fields
              return !['api_key', 'password_hash', 'email'].contains(e.key);
            }).map((e) {
              return Card(
                child: ListTile(
                  title: Text(e.key, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                  subtitle: Text(e.value.toString()),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
