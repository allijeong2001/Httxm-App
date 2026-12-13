import 'package:flutter/material.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/ui/pages/home_page.dart';

/// 应用根组件：全局主题 + 主页。
/// 侧滑返回由 iOS 风格的 Cupertino 手势在 Material 路由上天然支持
/// （Android 上使用系统返回键 + Navigator.pop）。
class XiaoShouJiApp extends StatelessWidget {
  const XiaoShouJiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '小手机',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const HomePage(),
      builder: (context, child) {
        return ScrollConfiguration(
          behavior: const _NoGlowScrollBehavior(),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}

/// 去掉滚动时的水波发光，保持极简视觉。
class _NoGlowScrollBehavior extends ScrollBehavior {
  const _NoGlowScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
