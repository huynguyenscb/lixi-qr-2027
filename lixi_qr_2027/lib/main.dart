import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lixi_qr_2027/app/constants.dart';
import 'package:lixi_qr_2027/app/router.dart';
import 'package:lixi_qr_2027/app/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProviderScope(child: LiXiQr2027App()));
}

class LiXiQr2027App extends StatelessWidget {
  const LiXiQr2027App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: TetTheme.light(),
      routerConfig: appRouter,
    );
  }
}
