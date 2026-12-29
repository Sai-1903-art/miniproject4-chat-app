import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_model.dart';
import '../providers/app_state_provider.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../widgets/user_tile.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';

/// Main dashboard displaying recent conversations and searchable registered users.
class ChatDashboardScreen extends StatefulWidget {
  const ChatDashboardScreen({super.key});

  @override
  State<ChatDashboardScreen> createState() => _ChatDashboardScreenState();
}

class _ChatDashboardScreenState extends State<ChatDashboardScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can sign back in anytime with your email.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AuthService>().signOut();
    }
  }

  void _openChat(UserModel peer) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(peerUser: peer),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final chatService = context.read<ChatService>();
    final appState = context.watch<AppStateProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final currentUid =
        appState.currentUser?.uid ?? authService.currentUser?.uid ?? '';

    if (currentUid.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Messages',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            if (appState.currentUser != null)
              Text(
                appState.currentUser!.displayName,
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: appState.isDarkMode ? 'Light mode' : 'Dark mode',
            onPressed: appState.toggleTheme,
            icon: Icon(
              appState.isDarkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ProfileScreen(),
                ),
              );
            },
            icon: appState.currentUser != null
                ? CircleAvatar(
                    radius: 15,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Text(
                      appState.currentUser!.initials,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  )
                : const Icon(Icons.person_outline_rounded),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() => _searchQuery = value.trim().toLowerCase());
              },
              decoration: InputDecoration(
                hintText: 'Search users by name or email...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: chatService.getUsersStream(currentUid),
              builder: (context, usersSnapshot) {
                if (usersSnapshot.connectionState == ConnectionState.waiting &&
                    !usersSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (usersSnapshot.hasError) {
                  return _EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Unable to load users',
                    subtitle: '${usersSnapshot.error}',
                  );
                }

                final allUsers = usersSnapshot.data ?? [];
                final userById = {for (final user in allUsers) user.uid: user};

                return StreamBuilder<List<ChatSummary>>(
                  stream: chatService.getRecentChatsStream(currentUid),
                  builder: (context, chatsSnapshot) {
                    final recentChats = chatsSnapshot.data ?? [];

                    final filteredUsers = allUsers.where((user) {
                      if (_searchQuery.isEmpty) return true;
                      return user.displayName
                              .toLowerCase()
                              .contains(_searchQuery) ||
                          user.email.toLowerCase().contains(_searchQuery);
                    }).toList();

                    final recentWithPeers = <({ChatSummary chat, UserModel peer})>[];
                    for (final chat in recentChats) {
                      final peer = userById[chat.peerId(currentUid)];
                      if (peer == null) continue;
                      if (_searchQuery.isNotEmpty &&
                          !peer.displayName
                              .toLowerCase()
                              .contains(_searchQuery) &&
                          !peer.email.toLowerCase().contains(_searchQuery)) {
                        continue;
                      }
                      recentWithPeers.add((chat: chat, peer: peer));
                    }

                    if (allUsers.isEmpty) {
                      return const _EmptyState(
                        icon: Icons.group_add_outlined,
                        title: 'No other users yet',
                        subtitle:
                            'Register a second account to start a real-time 1-on-1 chat.',
                      );
                    }

                    if (filteredUsers.isEmpty && recentWithPeers.isEmpty) {
                      return const _EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching users',
                        subtitle: 'Try a different name or email address.',
                      );
                    }

                    return ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        if (recentWithPeers.isNotEmpty) ...[
                          _SectionHeader(
                            title: 'Recent Chats',
                            count: recentWithPeers.length,
                          ),
                          ...recentWithPeers.map(
                            (item) => UserTile(
                              user: item.peer,
                              subtitle: item.chat.lastMessage,
                              timestamp: item.chat.lastMessageTime,
                              isLastMessageFromMe:
                                  item.chat.lastSenderId == currentUid,
                              onTap: () => _openChat(item.peer),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        _SectionHeader(
                          title: 'All Users',
                          count: filteredUsers.length,
                        ),
                        ...filteredUsers.map(
                          (user) => UserTile(
                            user: user,
                            onTap: () => _openChat(user),
                          ),
                        ),
                      ],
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
  });

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.primary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count',
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 56,
              color: colorScheme.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
