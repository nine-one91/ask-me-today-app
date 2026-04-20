// 앱 진입점. Hive·dotenv 초기화와 ProviderScope 장착만 한다.
// 실제 위젯 트리는 app.dart에서 구성한다. (현재는 Phase 0 스켈레톤)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  runApp(const _Placeholder());
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: const Scaffold(
        backgroundColor: Color(0xFF0E0E10),
        body: Center(
          child: Text(
            'ask_me_today',
            style: TextStyle(color: Color(0xFFF4F4F5)),
          ),
        ),
      ),
    );
  }
}
