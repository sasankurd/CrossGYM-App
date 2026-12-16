import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../messages/chat_screen.dart';
import '../profile/photo_picker.dart';
import 'post_card.dart';
import 'post_composer.dart';
import 'user_profile_screen.dart';

/// The Community body: your profile card and the feed, or search results
/// while [query] is not empty.
class SocialScreen extends StatefulWidget {
  const SocialScreen({super.key, this.query = ''});

  final String query;

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen> {
  bool _followingOnly = false;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final q = widget.query.trim().toLowerCase();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: q.isEmpty
          ? [const MyProfileCard(), const SizedBox(height: 16), ..._feed(state)]
          : _results(state, q),
    );
  }

  List<Widget> _results(AppState state, String q) {
    final people = [
      for (final u in state.otherUsers)
        if (u.name.toLowerCase().contains(q) ||
            u.handle.toLowerCase().contains(q) ||
            u.city.toLowerCase().contains(q))
          u,
    ];
    final posts = [
      for (final p in state.feed)
        if (p.text.toLowerCase().contains(q)) p,
    ];
    if (people.isEmpty && posts.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No people or posts match "${widget.query.trim()}".',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.gray400),
          ),
        ),
      ];
    }
    return [
      if (people.isNotEmpty) ...[
        const SectionLabel('People'),
        const SizedBox(height: 8),
        for (final u in people) ...[
          _UserTile(user: u),
          const SizedBox(height: 10),
        ],
      ],
      if (posts.isNotEmpty) ...[
        const SizedBox(height: 6),
        const SectionLabel('Posts'),
        const SizedBox(height: 8),
        for (final p in posts) ...[
          PostCard(post: p),
          const SizedBox(height: 12),
        ],
      ],
    ];
  }

  List<Widget> _feed(AppState state) {
    final posts = _followingOnly ? state.followingFeed : state.feed;
    return [
      const PostComposer(),
      const SizedBox(height: 12),
      Row(
        children: [
          ChoiceChip(
            label: const Text('For you'),
            selected: !_followingOnly,
            onSelected: (_) => setState(() => _followingOnly = false),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Following'),
            selected: _followingOnly,
            onSelected: (_) => setState(() => _followingOnly = true),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (posts.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Nothing here yet. Search for people to follow and see their posts.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.gray400),
          ),
        ),
      for (final p in posts) ...[
        PostCard(post: p),
        const SizedBox(height: 12),
      ],
    ];
  }
}

/// Conversations list, opened from the envelope button next to search.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ids = state.conversationIds;
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: ids.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No conversations yet. Search for someone and tap Message '
                  'on their profile.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.gray400),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final id in ids) ...[
                  _ConversationTile(userId: id),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

/// Your photo, name, bio, and follower / following counts.
class MyProfileCard extends StatelessWidget {
  const MyProfileCard({super.key});

  Future<void> _editBio(BuildContext context) async {
    final state = AppScope.of(context);
    final controller = TextEditingController(
        text: state.me.bio == 'Add a bio' ? '' : state.me.bio);
    final bio = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Your bio'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          maxLength: 160,
          decoration: const InputDecoration(hintText: 'Tell people about you'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (bio != null) state.setMyBio(bio);
  }

  void _showPeople(BuildContext context, String title, List<AppUser> users) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              Text(title, style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (users.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Nobody yet.',
                      style: TextStyle(color: AppColors.gray400)),
                ),
              for (final u in users) ...[
                _UserTile(user: u),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final me = state.me;
    final text = Theme.of(context).textTheme;
    final followers = state.followerUsers;
    final following = state.followingUsers;
    final primary = Theme.of(context).colorScheme.primary;
    return NeoCard(
      radius: 20,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover with the photo and name on top of it.
            SizedBox(
              height: 150,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (me.cover != null)
                    Image.memory(me.cover!,
                        fit: BoxFit.cover, gaplessPlayback: true)
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            primary.withValues(alpha: 0.35),
                            AppColors.container,
                          ],
                        ),
                      ),
                    ),
                  // Darkens the bottom so the name stays readable.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0xCC000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filledTonal(
                      tooltip: tr(context, 'Change cover photo'),
                      onPressed: () => editCoverPhoto(context),
                      icon: const Icon(Icons.image_outlined, size: 20),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => editProfilePhoto(context),
                          child: Stack(
                            children: [
                              UserAvatar(
                                  name: me.name, photo: me.photo, size: 64),
                              const Positioned(
                                right: 0,
                                bottom: 0,
                                child: CircleAvatar(
                                  radius: 11,
                                  backgroundColor: AppColors.container,
                                  child: Icon(Icons.photo_camera,
                                      size: 13, color: AppColors.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(me.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleLarge
                                      ?.copyWith(color: Colors.white)),
                              Text('@${me.handle}',
                                  style: mono(
                                      size: 12,
                                      weight: FontWeight.w500,
                                      color: Colors.white70)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 20,
                    children: [
                      _Count(
                        label: 'Followers',
                        value: followers.length,
                        onTap: () =>
                            _showPeople(context, 'Followers', followers),
                      ),
                      _Count(
                        label: 'Following',
                        value: following.length,
                        onTap: () =>
                            _showPeople(context, 'Following', following),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Followers are simulated in this demo.',
                    style: TextStyle(fontSize: 12, color: AppColors.gray400),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _editBio(context),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            me.bio,
                            style: text.bodyMedium?.copyWith(
                              color: me.bio == 'Add a bio'
                                  ? AppColors.gray400
                                  : AppColors.gray300,
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(Icons.edit_outlined,
                              size: 16, color: AppColors.gray400),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.onTap});

  final String label;
  final int value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.gray400)),
            ],
          ),
        ),
      );
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final following = state.isFollowing(user.id);
    const compact = Size(0, 36);
    return NeoCard(
      radius: 20,
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => UserProfileScreen(userId: user.id),
        ),
      ),
      child: Row(
        children: [
          UserAvatar(name: user.name, photo: user.photo, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: Theme.of(context).textTheme.titleMedium),
                Text(
                  '@${user.handle}',
                  style: mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppColors.gray400,
                  ),
                ),
                Text(
                  '${user.followers} followers - demo account',
                  style: mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppColors.gray300,
                  ),
                ),
              ],
            ),
          ),
          following
              ? OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: compact),
                  onPressed: () => state.toggleFollow(user.id),
                  child: const Text('Following'),
                )
              : FilledButton(
                  style: FilledButton.styleFrom(minimumSize: compact),
                  onPressed: () => state.toggleFollow(user.id),
                  child: const Text('Follow'),
                ),
        ],
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.userById(userId);
    final last = state.chatWith(userId).last;
    return NeoCard(
      radius: 20,
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ChatScreen(userId: userId)),
      ),
      child: Row(
        children: [
          UserAvatar(name: user?.name ?? '?', photo: user?.photo, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user?.name ?? 'Unknown',
                    style: Theme.of(context).textTheme.titleMedium),
                Text(
                  last.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.gray300),
                ),
              ],
            ),
          ),
          Text(
            ago(last.sentAt),
            style: mono(size: 11, weight: FontWeight.w500, color: AppColors.gray400),
          ),
        ],
      ),
    );
  }
}
