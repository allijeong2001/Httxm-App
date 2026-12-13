import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/app.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/chat_provider.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 极简风：状态栏黑色图标
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  final appState = AppState();
  await appState.init();

  final maskProvider = MaskProvider(appState);
  await maskProvider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: maskProvider),
        ChangeNotifierProvider(create: (_) => ChatProvider(appState)),
      ],
      child: const XiaoShouJiApp(),
    ),
  );
}
