import 'package:material_ui/material_ui.dart';

import 'core/theme/aura_theme.dart';
import 'features/shell/aura_shell_page.dart';

void main() {
  runApp(const AuraBoxApp());
}

class AuraBoxApp extends StatelessWidget {
  const AuraBoxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AuraBox',
      debugShowCheckedModeBanner: false,
      theme: AuraTheme.dark,
      darkTheme: AuraTheme.dark,
      themeMode: ThemeMode.dark,
      home: const AuraShellPage(),
    );
  }
}