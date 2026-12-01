import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/shell_tab.dart';
import '../../../core/navigation/tab_reselect.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/routes/app_router.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../ads/widgets/boost_post_sheet.dart';
import '../../mutual_confidence/models/public_trust_profile.dart';
import '../../mutual_confidence/services/trust_profile_service.dart';
import '../../posts/controllers/post_controller.dart';
import '../../posts/models/post_model.dart';
import 'package:civic_citizen/shared/widgets/wave_header.dart';
import 'package:civic_citizen/shared/widgets/posts_board.dart';
import 'package:civic_citizen/features/posts/services/post_service.dart';

Future<void> _showDeleteConfirm(BuildContext context, PostModel post) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete post?'),
      content: Text('Delete "${post.title}"? This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    await context.read<PostController>().deletePost(post.id);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Post deleted')));
    }
  }
}

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView>
    with TabReselectListener {
  final _scrollController = ScrollController();

  @override
  int get shellTabIndex => ShellTab.profile;

  @override
  void onTabReselected() => scrollToTop(_scrollController);

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthController>();
    final user = auth.user;
    if (user == null) {
      return Scaffold(
        body: Center(
          child: Text('Please sign in', style: theme.textTheme.bodyLarge),
        ),
      );
    }
    final c = AppTheme.colors(context);
    final hasPhoto = user.photoUrl?.trim().isNotEmpty == true;
    final initial = (user.displayName?.isNotEmpty == true
            ? user.displayName![0]
            : user.email?[0] ?? '?')
        .toUpperCase();
    return Scaffold(
      backgroundColor: c.isDark ? c.page : AppTheme.warmCream,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 230,
              child: Stack(
                children: [
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 176,
                    child: WaveHeaderBackground(),
                  ),
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 4,
                    right: 8,
                    child: IconButton(
                      onPressed: () => navigatorKey.currentState
                          ?.pushNamed(AppConstants.routeSettings),
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Center(
                      child: SizedBox(
                        width: 108,
                        height: 108,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: CircleAvatar(
                                radius: 48,
                                backgroundColor: c.sage,
                                backgroundImage: hasPhoto
                                    ? NetworkImage(user.photoUrl!)
                                    : null,
                                child: hasPhoto
                                    ? null
                                    : Text(
                                        initial,
                                        style: theme.textTheme.headlineMedium
                                            ?.copyWith(
                                          color: AppTheme.olive,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Material(
                                color: AppTheme.olive,
                                elevation: 2,
                                shadowColor: Colors.black26,
                                shape: const CircleBorder(
                                  side: BorderSide(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => navigatorKey.currentState
                                      ?.pushNamed(AppConstants.routeEditProfile),
                                  child: const SizedBox(
                                    width: 30,
                                    height: 30,
                                    child: Icon(
                                      Icons.photo_camera_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              user.displayName ?? 'User',
              textAlign: TextAlign.center,
              style: theme.appBarTheme.titleTextStyle?.copyWith(
                color: c.ink,
                fontSize: 26,
              ),
            ),
            if (user.email != null) ...[
              const SizedBox(height: 4),
              Text(
                user.email!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.inkMuted,
                ),
              ),
            ],
            const SizedBox(height: 10),
            StreamBuilder<PublicTrustProfile?>(
              stream: context.read<TrustProfileService>().watchProfile(user.uid),
              builder: (context, trustSnap) {
                final trust = trustSnap.data;
                final verified = trust?.isVerified == true;
                return Column(
                  children: [
                    if (verified)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: c.sage,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: c.olive,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Community Helper',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: c.olive,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: StreamBuilder<List<PostModel>>(
                        stream: context
                            .read<PostService>()
                            .watchPostsByAuthor(user.uid),
                        builder: (context, postsSnap) {
                          final posts = postsSnap.data?.length ?? 0;
                          return Row(
                            children: [
                              _Stat(label: 'Posts', value: '$posts'),
                              const SizedBox(width: 10),
                              _Stat(
                                label: 'Helps',
                                value:
                                    '${trust?.totalCompletedHandshakes ?? 0}',
                              ),
                              const SizedBox(width: 10),
                              _Stat(
                                label: 'Badges',
                                value: verified ? '1' : '0',
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _MenuCard(
                children: [
                  _MenuTile(
                    icon: Icons.article_outlined,
                    label: 'My Posts',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const _MyPostsPage(),
                      ),
                    ),
                  ),
                  _MenuTile(
                    icon: Icons.bookmark_border_rounded,
                    label: 'Saved Posts',
                    onTap: () => navigatorKey.currentState?.pushNamed(
                      AppConstants.routeFavourites,
                    ),
                  ),
                  _MenuTile(
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifications',
                    onTap: () => navigatorKey.currentState?.pushNamed(
                      AppConstants.routeNotifications,
                    ),
                  ),
                  _MenuTile(
                    icon: Icons.shield_outlined,
                    label: 'Help & Support',
                    onTap: () => navigatorKey.currentState?.pushNamed(
                      AppConstants.routeHelpSupport,
                    ),
                  ),
                  _MenuTile(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () => navigatorKey.currentState?.pushNamed(
                      AppConstants.routeSettings,
                    ),
                  ),
                  _MenuTile(
                    icon: Icons.event_outlined,
                    label: 'Community events',
                    onTap: () => navigatorKey.currentState?.pushNamed(
                      AppConstants.routeEvents,
                    ),
                  ),
                  _MenuTile(
                    icon: Icons.campaign_outlined,
                    label: 'Run an ad',
                    onTap: () => navigatorKey.currentState?.pushNamed(
                      AppConstants.routeCreateAd,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextButton.icon(
                onPressed: () async {
                  await auth.signOut();
                  if (context.mounted) {
                    navigatorKey.currentState?.pushNamedAndRemoveUntil(
                      AppConstants.routeLogin,
                      (_) => false,
                    );
                  }
                },
                icon: Icon(Icons.logout_rounded, color: c.burgundySoft),
                label: Text(
                  'Log Out',
                  style: TextStyle(
                    color: c.burgundySoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: c.burgundyInk,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}

/// The user's own posts in the shared posts board (Active, Boosted,
/// Fulfilled). Agreement and recovery records open from the post details.
class _MyPostsPage extends StatelessWidget {
  const _MyPostsPage();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const WaveHeaderBackground(),
        bottom: const WaveHeaderSpacer(),
        title: const Text('My Posts'),
      ),
      body: user == null
          ? const Center(child: Text('Please sign in'))
          : StreamBuilder<List<PostModel>>(
              stream: context.read<PostService>().watchPostsByAuthor(user.uid),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return PostsBoard(
                  posts: snap.data!,
                  emptyMessage: 'No posts yet',
                  emptyAction: FilledButton.icon(
                    onPressed: () => navigatorKey.currentState
                        ?.pushNamed(AppConstants.routeCreatePost),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Create your first post'),
                  ),
                  onView: (p) => navigatorKey.currentState?.pushNamed(
                    AppConstants.routePostDetail,
                    arguments: p,
                  ),
                  actionsFor: (p) => [
                    if (!p.isFulfilled)
                      const PostsBoardAction(
                        id: 'edit',
                        icon: Icons.edit_outlined,
                        label: 'Edit',
                      ),
                    if (!p.isFulfilled && !p.isSponsored && !p.isSponsorPaused)
                      const PostsBoardAction(
                        id: 'boost',
                        icon: Icons.rocket_launch_outlined,
                        label: 'Boost',
                      ),
                    if (p.hasAdHistory)
                      const PostsBoardAction(
                        id: 'insights',
                        icon: Icons.insights_rounded,
                        label: 'Ad insights',
                      ),
                    const PostsBoardAction(
                      id: 'delete',
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      danger: true,
                    ),
                  ],
                  onAction: (p, id) {
                    switch (id) {
                      case 'edit':
                        navigatorKey.currentState?.pushNamed(
                          AppConstants.routeEditPost,
                          arguments: p,
                        );
                      case 'boost':
                        showBoostPostDialog(context, p);
                      case 'insights':
                        showPostInsights(context, p);
                      case 'delete':
                        _showDeleteConfirm(context, p);
                    }
                  },
                );
              },
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = AppTheme.colors(context);
    final theme = Theme.of(context);
    return Expanded(
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.subtleBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(color: c.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<_MenuTile> children;

  @override
  Widget build(BuildContext context) {
    final c = AppTheme.colors(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.subtleBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(height: 1, thickness: 1, color: c.subtleBorder),
          ],
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppTheme.colors(context);
    return ListTile(
      leading: Icon(icon, color: c.ink),
      title: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: c.inkMuted),
      onTap: onTap,
    );
  }
}
