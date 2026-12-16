import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/message_icon.dart';
import '../../core/tokens.dart';
import '../profile/connections_screen.dart';
import '../profile/photo_picker.dart';
import '../profile/profile_screen.dart';
import '../profile/settings_screen.dart';
import '../rank/rank_widgets.dart';
import '../social/social_screen.dart';

/// The Community tab. A search bar and the messages button sit on top. The
/// three-dot menu holds Profile photo, Profile, Ranking, Settings and
/// Connections.
class CommunityTab extends StatefulWidget {
  const CommunityTab({super.key});

  @override
  State<CommunityTab> createState() => _CommunityTabState();
}

class _CommunityTabState extends State<CommunityTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(BuildContext context, String item) {
    if (item == 'photo') {
      editProfilePhoto(context);
      return;
    }
    final Widget page = switch (item) {
      'profile' => Scaffold(
          appBar: AppBar(title: const Text('Profile')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: const ProfileScreen(),
            ),
          ),
        ),
      'ranking' => Scaffold(
          appBar: AppBar(title: const Text('Ranking')),
          body: const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: LeaderboardView(),
          ),
        ),
      'settings' => const SettingsScreen(),
      _ => const ConnectionsScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: tr(context, 'Search people and posts'),
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr(context, 'Clear search'),
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(_search.clear),
                          ),
                  ),
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Messages'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => const MessagesScreen()),
                ),
                icon: const MessageIcon(color: AppColors.text),
              ),
              PopupMenuButton<String>(
                tooltip: tr(context, 'More'),
                icon: const Icon(Icons.more_vert, color: AppColors.text),
                onSelected: (v) => _open(context, v),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'photo',
                    child: _MenuRow(
                        Icons.photo_camera_outlined, 'Profile photo'),
                  ),
                  PopupMenuItem(
                    value: 'profile',
                    child: _MenuRow(Icons.person_outline, 'Profile'),
                  ),
                  PopupMenuItem(
                    value: 'ranking',
                    child: _MenuRow(Icons.emoji_events_outlined, 'Ranking'),
                  ),
                  PopupMenuItem(
                    value: 'settings',
                    child: _MenuRow(Icons.settings_outlined, 'Settings'),
                  ),
                  PopupMenuItem(
                    value: 'connections',
                    child: _MenuRow(Icons.watch_outlined, 'Connections'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(child: SocialScreen(query: _search.text)),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 20, color: AppColors.gray300),
          const SizedBox(width: 12),
          Text(label),
        ],
      );
}
