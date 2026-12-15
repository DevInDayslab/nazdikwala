import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../profile/data/report_repository.dart';
import '../../../../core/utils/share_link.dart';
import '../../../posts/data/explore_post.dart';
import '../../../posts/presentation/post_gallery_screen.dart';
import '../../../stories/presentation/story_widgets.dart';

/// What goes out with a post's link when it is shared.
String postShareMessage(ExplorePost post) {
  final caption = post.caption.trim();
  return caption.isEmpty
      ? 'A post from ${post.shop.name} on Gloxal'
      : '$caption\n\n${post.shop.name} on Gloxal';
}

/// The link a post is shared with. Local posts have no page, so they share
/// their shop.
String postShareLink(ExplorePost post) =>
    post.isLocal ? ShareLinks.shop(post.shop.id) : ShareLinks.post(post.id);

/// Explore's All tab: one post per card, like an Instagram feed. The shop
/// sits on top, the photos swipe, and Like / Share / Visit sit underneath
/// with the caption.
class ExplorePostFeed extends StatefulWidget {
  const ExplorePostFeed({
    super.key,
    required this.posts,
    required this.onOpenPost,
    required this.onOpenShop,
    required this.isFollowing,
    required this.onFollow,
    this.onRefresh,
    this.isLoading = false,
    this.footer,
  });

  final List<ExplorePost> posts;
  final bool isLoading;
  final ValueChanged<ExplorePost> onOpenPost;
  final ValueChanged<PostShop> onOpenShop;
  final bool Function(PostShop shop) isFollowing;
  final ValueChanged<PostShop> onFollow;
  final Future<void> Function()? onRefresh;
  final Widget? footer;

  @override
  State<ExplorePostFeed> createState() => _ExplorePostFeedState();
}

class _ExplorePostFeedState extends State<ExplorePostFeed> {
  final Set<String> _warmed = {};

  /// Starts loading the first photo of the first few posts, so they are
  /// already there when the feed shows or scrolls to them.
  void _preload() {
    for (final post in widget.posts.take(4)) {
      if (post.images.isEmpty) continue;
      final url = post.images.first;
      if (_warmed.add(url)) {
        precacheImage(NetworkImage(url), context).catchError((_) {});
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _preload();
  }

  @override
  void didUpdateWidget(ExplorePostFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    _preload();
  }

  @override
  Widget build(BuildContext context) {
    final posts = widget.posts;
    final isLoading = widget.isLoading;
    final footer = widget.footer;
    final onRefresh = widget.onRefresh;
    final r = context.r;
    final bottom = r.rh(96) + MediaQuery.paddingOf(context).bottom;
    final Widget body;
    if (posts.isEmpty) {
      body = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: r.rh(320),
            child: Center(
              child: isLoading
                  ? const CircularProgressIndicator(color: AppColors.navy)
                  : Text(
                      'Nothing to show nearby yet.',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        color: AppColors.textSecondary,
                      ),
                    ),
            ),
          ),
        ],
      );
    } else {
      body = ListView.separated(
        key: const Key('explore-post-feed'),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(r.rw(12), r.rh(10), r.rw(12), bottom),
        itemCount: posts.length + (footer == null ? 0 : 1),
        separatorBuilder: (_, _) => SizedBox(height: r.rh(14)),
        itemBuilder: (context, index) {
          if (index == posts.length) return footer!;
          final post = posts[index];
          return PostCard(
            post: post,
            following: widget.isFollowing(post.shop),
            // Posts built from products have no page of their own.
            onOpenPost: post.isLocal ? null : () => widget.onOpenPost(post),
            onOpenShop: () => widget.onOpenShop(post.shop),
            onFollow: () => widget.onFollow(post.shop),
          );
        },
      );
    }
    return RefreshIndicator(
      color: AppColors.navy,
      onRefresh: onRefresh ?? () async {},
      child: body,
    );
  }
}

/// One post, as a card. [fullCaption] shows the whole caption, for the
/// post's own page. Without [onOpenPost] a tap on the photo does nothing.
class PostCard extends ConsumerStatefulWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.following,
    required this.onOpenShop,
    required this.onFollow,
    this.onOpenPost,
    this.fullCaption = false,
  });

  final ExplorePost post;
  final bool following;
  final VoidCallback? onOpenPost;
  final VoidCallback onOpenShop;
  final VoidCallback onFollow;
  final bool fullCaption;

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  final _pages = PageController(viewportFraction: 0.93);
  var _page = 0;
  var _expanded = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, {
    bool danger = false,
  }) {
    final color = danger ? AppColors.error : AppColors.navy;
    return PopupMenuItem<String>(
      value: value,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _report() async {
    final post = widget.post;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report this post?'),
        content: const Text('Our team will review it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Report'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Thanks. We will take a look.';
    try {
      await ref
          .read(reportRepositoryProvider)
          .createReport(
            reason: ShopReportReasonApi.other,
            vendorId: post.shop.id,
            details: 'Post ${post.id}',
          );
    } catch (_) {
      message = 'Could not send the report. Sign in and try again.';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final post = widget.post;
    final shop = post.shop;
    final category = (shop.category ?? '').trim();
    final liked = ref.watch(postLikesProvider)[post.id] ?? post.liked;
    final notifier = ref.read(postLikesProvider.notifier);
    final caption = post.caption.trim();
    // What the shop is, when it posted, how far it is.
    final details = [
      if (category.isNotEmpty) category,
      ?post.age,
      if (post.distanceLabel != null)
        // "100+ m" reads "100+ meters away"; km stays "1.2 km away".
        '${post.distanceLabel!.replaceFirst(RegExp(r' m$'), ' meters')} away',
    ].join('  •  ');
    final longCaption = caption.length > 90;

    Widget placeholder() => Icon(
      LucideIcons.package,
      size: r.rw(56),
      color: AppColors.navy.withValues(alpha: 0.35),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r.rw(22)),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: r.rh(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: widget.onOpenShop,
            borderRadius: BorderRadius.vertical(top: Radius.circular(r.rw(22))),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(12),
                r.rh(12),
                r.rw(4),
                r.rh(10),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.brandOrange.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                    ),
                    child: ShopAvatar(url: shop.imageUrl, size: r.rw(42)),
                  ),
                  SizedBox(width: r.rw(10)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shop.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(15),
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                            height: 1.2,
                          ),
                        ),
                        if (details.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(top: r.rh(2)),
                            child: Text(
                              details,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(12),
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!widget.following) ...[
                    SizedBox(width: r.rw(6)),
                    _FollowButton(onTap: widget.onFollow),
                  ],
                  PopupMenuButton<String>(
                    tooltip: 'More',
                    icon: const Icon(
                      LucideIcons.ellipsis,
                      color: AppColors.navy,
                    ),
                    padding: EdgeInsets.zero,
                    color: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    elevation: 8,
                    shadowColor: AppColors.navy.withValues(alpha: 0.25),
                    offset: const Offset(0, 36),
                    constraints: const BoxConstraints(
                      minWidth: 132,
                      maxWidth: 150,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    onSelected: (value) {
                      if (value == 'unfollow') widget.onFollow();
                      if (value == 'visit') widget.onOpenShop();
                      if (value == 'report') _report();
                    },
                    itemBuilder: (_) => [
                      _menuItem('visit', LucideIcons.store, 'Visit shop'),
                      if (widget.following) ...[
                        const _MenuDivider(),
                        _menuItem(
                          'unfollow',
                          LucideIcons.userMinus,
                          'Unfollow',
                        ),
                      ],
                      const _MenuDivider(),
                      _menuItem(
                        'report',
                        LucideIcons.flag,
                        'Report',
                        danger: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // The next photo peeks in, so it is clear the post swipes.
          AspectRatio(
            aspectRatio: 1 / 0.92,
            child: PageView.builder(
              controller: _pages,
              padEnds: false,
              itemCount: post.images.isEmpty ? 1 : post.images.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) {
                final image = post.images.isEmpty ? null : post.images[i];
                final last =
                    i == (post.images.isEmpty ? 0 : post.images.length - 1);
                return Padding(
                  padding: EdgeInsets.only(
                    left: i == 0 ? r.rw(10) : r.rw(4),
                    right: last ? r.rw(10) : r.rw(4),
                  ),
                  child: GestureDetector(
                    // The feed opens the post; the post page opens the photos.
                    onTap:
                        widget.onOpenPost ??
                        (widget.fullCaption && post.images.isNotEmpty
                            ? () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  fullscreenDialog: true,
                                  builder: (_) => PostGalleryScreen(
                                    images: post.images,
                                    initialPage: i,
                                  ),
                                ),
                              )
                            : null),
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(r.rw(16)),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(r.rw(16)),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(
                              color: AppColors.navySoft,
                              child: image == null
                                  ? Center(child: placeholder())
                                  : Image.network(
                                      image,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          Center(child: placeholder()),
                                    ),
                            ),
                            if (post.images.length > 1)
                              Positioned(
                                right: r.rw(10),
                                top: r.rw(10),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: r.rw(9),
                                    vertical: r.rh(3),
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${i + 1}/${post.images.length}',
                                    style: GoogleFonts.figtree(
                                      fontSize: r.sp(12),
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(r.rw(4), r.rh(4), r.rw(12), 0),
            child: Row(
              children: [
                // One heart for the whole post, whichever photo is showing.
                // Liked posts are kept in Saved.
                IconButton(
                  tooltip: liked ? 'Unlike' : 'Like',
                  onPressed: () => notifier.toggle(post),
                  icon: Icon(
                    liked ? Icons.favorite_rounded : LucideIcons.heart,
                    size: r.sp(25),
                    color: liked ? AppColors.error : AppColors.navy,
                  ),
                ),
                IconButton(
                  tooltip: 'Share',
                  onPressed: () => shareLink(
                    context,
                    message: postShareMessage(post),
                    link: postShareLink(post),
                    imageUrl: post.images.isEmpty ? null : post.images.first,
                  ),
                  icon: Icon(
                    LucideIcons.share2,
                    size: r.sp(23),
                    color: AppColors.navy,
                  ),
                ),
                const Spacer(),
                if (post.images.length > 1)
                  for (var i = 0; i < post.images.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: i == _page ? 7 : 5,
                      height: i == _page ? 7 : 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _page
                            ? AppColors.brandOrange
                            : AppColors.navy.withValues(alpha: 0.2),
                      ),
                    ),
                const Spacer(),
                OutlinedButton(
                  onPressed: widget.onOpenShop,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brandOrange,
                    side: const BorderSide(color: AppColors.brandOrange),
                    visualDensity: VisualDensity.compact,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Visit shop',
                    style: GoogleFonts.figtree(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          if (caption.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(4), r.rw(16), 0),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.fullCaption || !longCaption
                    ? null
                    : () => setState(() => _expanded = !_expanded),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: caption,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(14.5),
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: AppColors.navy.withValues(alpha: 0.88),
                        ),
                      ),
                      if (longCaption && !widget.fullCaption)
                        TextSpan(
                          text: _expanded ? '  less' : '  more',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  maxLines: widget.fullCaption || _expanded ? null : 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuDivider extends PopupMenuEntry<String> {
  const _MenuDivider();

  @override
  double get height => 1;

  @override
  bool represents(String? value) => false;

  @override
  State<_MenuDivider> createState() => _MenuDividerState();
}

class _MenuDividerState extends State<_MenuDivider> {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: AppColors.border);
}

/// Follows a shop, which is the same as saving it as a favourite. Once
/// followed, the menu offers Unfollow instead.
class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Semantics(
      button: true,
      label: 'Follow shop',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(5),
          ),
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Follow',
            style: GoogleFonts.figtree(
              fontSize: r.sp(12.5),
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
