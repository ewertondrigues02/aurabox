import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'core/theme/aura_colors.dart';
import 'core/theme/aura_theme.dart';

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
      home: const _BootstrapHomePage(),
    );
  }
}

class _BootstrapHomePage extends StatelessWidget {
  const _BootstrapHomePage();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AuraBox'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Symbols.cloud_sync_rounded),
            tooltip: 'Sincronização',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AuraColors.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Symbols.album_rounded,
                    color: AuraColors.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Núcleo pronto', style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Tema escuro exclusivo, UUID v4 e cache LRU de 1 GB ativos.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}