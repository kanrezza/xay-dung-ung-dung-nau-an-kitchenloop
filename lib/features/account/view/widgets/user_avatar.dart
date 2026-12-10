import 'package:flutter/material.dart';

import '../../../../app_theme.dart';
import '../../../recipes/view/widgets/recipe_image.dart';
import '../../data/profile_repository.dart';

/// Ảnh đại diện tròn: ảnh đã tải lên, hoặc chữ cái đầu trên nền màu đồng nhạt.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.profile, this.radius = 24});

  final UserProfile? profile;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    final scheme = Theme.of(context).colorScheme;
    final initials = Container(
      key: const Key('avatar_initials'),
      width: size,
      height: size,
      alignment: Alignment.center,
      // Nền màu đồng nhạt, chữ cái có chân màu đồng đậm (spec 008).
      decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.tertiaryContainer),
      child: Text(
        profile?.initials ?? '',
        style: TextStyle(
          color: scheme.onTertiaryContainer,
          fontSize: radius * 0.78,
          fontWeight: FontWeight.w600,
          fontFamily: displayFamily,
          fontFamilyFallback: displayFallback,
        ),
      ),
    );
    final bytes = profile?.avatarBytes;
    if (bytes != null) {
      return ClipOval(
        key: const Key('avatar_photo'),
        child: Image.memory(bytes, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true,
            errorBuilder: (_, __, ___) => initials),
      );
    }
    final url = profile?.avatarUrl;
    if (url == null) return initials;
    return RecipeImage(key: const Key('avatar_photo'), url: url, width: size, height: size, borderRadius: radius, fallback: initials);
  }
}
