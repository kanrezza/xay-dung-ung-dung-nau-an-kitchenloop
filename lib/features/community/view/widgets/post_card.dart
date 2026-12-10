import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../home/view/widgets/recipe_cover.dart';
import '../../../recipes/view/display_helpers.dart';
import '../../models/community_post.dart';
import 'like_button.dart';

/// "14/11" — ngày đăng ngắn gọn.
String postDate(DateTime? d) => d == null ? '' : '${d.day}/${d.month}';

/// Tổng thời gian nấu của bài (dùng chung định dạng với công thức).
String formatPostCookTime(int seconds) => formatCookTime(seconds);

/// Một bài trong danh sách cộng đồng: ảnh minh hoạ, tên món, người đăng, thời gian nấu.
class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post, required this.isMine, required this.onTap});

  final CommunityPost post;
  final bool isMine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final secs = post.steps.fold<int>(0, (sum, s) => sum + (s.durationSec ?? 0));
    final badges = postBadges(post);
    // Thẻ trắng bo góc lớn, ảnh món bo góc bên trái (spec 010).
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: RecipeCover(title: post.title, imageUrl: '', width: 100, height: 100, iconSize: 32),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badges.isNotEmpty) ...[Wrap(spacing: 4, children: badges), const SizedBox(height: 6)],
                      Text(
                        post.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, height: 1.25, fontWeight: FontWeight.w700, color: scheme.onSurface),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              isMine ? 'community.yours'.tr() : 'community.by'.tr(args: [post.authorName]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(color: isMine ? scheme.tertiary : scheme.onSurfaceVariant),
                            ),
                          ),
                          if (post.createdAt != null) Text(' · ${postDate(post.createdAt)}', style: theme.textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (secs > 0) formatCookTime(secs),
                          'recipes.info_servings'.plural(post.baseServings),
                          'recipes.n_ingredients'.plural(post.ingredients.length),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                LikeButton(post: post, compact: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
