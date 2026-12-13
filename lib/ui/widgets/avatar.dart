import 'dart:io';

import 'package:flutter/material.dart';
import 'package:xiaoshouji/core/theme.dart';

/// 圆形头像：有本地图片则显示，否则显示名字首字（极简黑白）。
class Avatar extends StatelessWidget {
  final String? imagePath;
  final String name;
  final double size;

  const Avatar({
    super.key,
    this.imagePath,
    required this.name,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.line,
        shape: BoxShape.circle,
        image: (imagePath != null && imagePath!.isNotEmpty)
            ? DecorationImage(
                image: FileImage(File(imagePath!)),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: (imagePath != null && imagePath!.isNotEmpty)
          ? null
          : Center(
              child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: TextStyle(
                  color: AppTheme.muted,
                  fontSize: size * 0.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
    );
  }
}
