import 'package:flutter/material.dart';

import 'theme.dart';

class VolunteerAvatar extends StatelessWidget {
  const VolunteerAvatar({super.key, required this.userId, this.size = 40});
  final String userId;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: ColoredBox(
          color: userId == 'muiz' ? AppColors.saffron : const Color(0xffebd9ff),
          child: SizedBox.square(
            dimension: size,
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minWidth: size * 1.3,
              maxWidth: size * 1.3,
              minHeight: size * 1.95,
              maxHeight: size * 1.95,
              child: Image.asset('lib/core/avatars/$userId.png',
                  cacheWidth: 180, excludeFromSemantics: true),
            ),
          ),
        ),
      );
}
