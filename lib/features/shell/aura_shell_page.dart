import 'package:aurabox/core/drive/sync_state_model.dart';
import 'package:aurabox/core/media_naming/media_naming_engine.dart';
import 'package:aurabox/core/storage/storage_entry_model.dart';
import 'package:aurabox/core/storage/storage_quota_config.dart';
import 'package:aurabox/core/theme/aura_colors.dart';
import 'package:aurabox/features/shell/aura_media_item.dart';
import 'package:aurabox/features/shell/widgets/aura_mini_player.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

class AuraShellPage extends StatefulWidget {
  const AuraShellPage({super.key});

  @override
  State<AuraShellPage> createState() => _AuraShellPageState();
}

class _AuraShellPageState extends State<AuraShellPage> {
  int _selectedIndex = 0;
  int _activeMediaIndex = 0;
  bool _isPlaying = false;
  double _progress = 0.35;
  DriveFolderScope _activeScope = DriveFolderScope.appPrivado;

  final List<AuraMediaItem> _items = [
    const AuraMediaItem(
      mediaId: '550e8400-e29b-41d4-a716-446655440000',
      title: 'Samba de Verão (Ao Vivo)',
      subtitle: 'FLAC Lossless • 512x512 WebP',
      slug: 'samba_de_verao_ao_vivo',
      kind: MediaKind.audio,
      extension: 'flac',
      sizeBytes: 64 * 1024 * 1024,
      scope: DriveFolderScope.appPrivado,
      accountKey: 'acc_ewerton',
      bucket: StorageBucket.offline,
      isPinned: true,
      duration: Duration(minutes: 4, seconds: 18),
    ),
    const AuraMediaItem(
      mediaId: '550e8400-e29b-41d4-a716-446655440001',
      title: 'Sessão Família — 1080p',
      subtitle: 'MP4 1080p • Par sincronizado',
      slug: 'sessao_familia_1080p',
      kind: MediaKind.video,
      extension: 'mp4',
      sizeBytes: 380 * 1024 * 1024,
      scope: DriveFolderScope.appFamilia,
      accountKey: 'acc_ewerton',
      bucket: StorageBucket.cache,
      isPinned: false,
      duration: Duration(minutes: 12, seconds: 4),
    ),
  ];

  AuraMediaItem get _currentItem => _items[_activeMediaIndex];

  int get _totalUsedBytes =>
      _items.fold<int>(0, (sum, item) => sum + item.sizeBytes);

  int get _pinnedBytes => _items
      .where((item) => item.isPinned)
      .fold<int>(0, (sum, item) => sum + item.sizeBytes);

  void _togglePin(int index) {
    final current = _items[index];
    final nextPinned = !current.isPinned;
    setState(() {
      _items[index] = current.copyWith(
        isPinned: nextPinned,
        bucket: nextPinned ? StorageBucket.offline : StorageBucket.cache,
      );
    });
  }

  void _openPlayerSheet() {
    final item = _currentItem;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AuraColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AuraColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    height: 164,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AuraColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AuraColors.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.kind == MediaKind.video
                              ? Symbols.smart_display_rounded
                              : Symbols.album_rounded,
                          size: 48,
                          color: AuraColors.accent,
                        ),
                        const SizedBox(height: 8),
                        Text(item.mediaFileName, style: textTheme.labelMedium),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(item.title, style: textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    '${item.subtitle} • ${item.scope.folderName}',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  Slider(
                    value: _progress,
                    onChanged: (value) {
                      setState(() => _progress = value);
                      setModalState(() {});
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () {
                          final idx = _items.indexWhere(
                            (e) => e.mediaId == item.mediaId,
                          );
                          if (idx >= 0) {
                            _togglePin(idx);
                            setModalState(() {});
                          }
                        },
                        icon: Icon(
                          item.isPinned
                              ? Symbols.keep_rounded
                              : Symbols.keep_off_rounded,
                          color: item.isPinned
                              ? AuraColors.success
                              : AuraColors.textSecondary,
                        ),
                        tooltip: 'Fixar offline',
                      ),
                      FilledButton.icon(
                        onPressed: () {
                          setState(() => _isPlaying = !_isPlaying);
                          setModalState(() {});
                        },
                        icon: Icon(
                          _isPlaying
                              ? Symbols.pause_rounded
                              : Symbols.play_arrow_rounded,
                        ),
                        label: Text(_isPlaying ? 'Pausar' : 'Reproduzir'),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Symbols.close_rounded),
                        tooltip: 'Fechar',
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLibraryTab(TextTheme textTheme) {
    final filtered = _items
        .where((item) => item.scope == _activeScope)
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        SegmentedButton<DriveFolderScope>(
          segments: const [
            ButtonSegment(
              value: DriveFolderScope.appPrivado,
              label: Text('App_Privado'),
              icon: Icon(Symbols.lock_rounded),
            ),
            ButtonSegment(
              value: DriveFolderScope.appFamilia,
              label: Text('App_Familia'),
              icon: Icon(Symbols.group_rounded),
            ),
          ],
          selected: {_activeScope},
          onSelectionChanged: (selection) {
            setState(() => _activeScope = selection.first);
          },
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Nenhum item sincronizado em ${_activeScope.folderName}.',
                style: textTheme.bodyMedium,
              ),
            ),
          )
        else
          for (var i = 0; i < _items.length; i++)
            if (_items[i].scope == _activeScope) ...[
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AuraColors.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _items[i].kind == MediaKind.video
                          ? Symbols.smart_display_rounded
                          : Symbols.music_note_rounded,
                      color: AuraColors.accent,
                    ),
                  ),
                  title: Text(_items[i].title, style: textTheme.titleMedium),
                  subtitle: Text(
                    '${_items[i].subtitle} • ${_items[i].bucket.name}',
                    style: textTheme.bodyMedium,
                  ),
                  trailing: IconButton(
                    onPressed: () => _togglePin(i),
                    icon: Icon(
                      _items[i].isPinned
                          ? Symbols.keep_rounded
                          : Symbols.keep_off_rounded,
                      color: _items[i].isPinned
                          ? AuraColors.success
                          : AuraColors.textSecondary,
                    ),
                    tooltip: _items[i].isPinned
                        ? 'Remover do offline'
                        : 'Fixar offline',
                  ),
                  onTap: () {
                    setState(() {
                      _activeMediaIndex = i;
                      _isPlaying = true;
                    });
                    _openPlayerSheet();
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
      ],
    );
  }

  Widget _buildAccountsTab(TextTheme textTheme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(
              Symbols.account_circle_rounded,
              color: AuraColors.accent,
            ),
            title: Text('acc_ewerton', style: textTheme.titleMedium),
            subtitle: Text(
              'Conta principal • sync_state.json ativo',
              style: textTheme.bodyMedium,
            ),
            trailing: const Icon(
              Symbols.check_circle_rounded,
              color: AuraColors.success,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(
              Symbols.folder_shared_rounded,
              color: AuraColors.textSecondary,
            ),
            title: Text('App_Familia', style: textTheme.titleMedium),
            subtitle: Text(
              'Merge determinístico por revision e UUID v4',
              style: textTheme.bodyMedium,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStorageTab(TextTheme textTheme) {
    final ratio =
        (_totalUsedBytes / StorageQuotaConfig.maxTotalBytes).clamp(0.0, 1.0);
    final usedMb = (_totalUsedBytes / (1024 * 1024)).toStringAsFixed(0);
    final pinnedMb = (_pinnedBytes / (1024 * 1024)).toStringAsFixed(0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cota agregada LRU', style: textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  '$usedMb MB usados de 1024 MB ($pinnedMb MB fixados em offline/)',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(999),
                  backgroundColor: AuraColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AuraColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titles = ['Biblioteca', 'Contas', 'Armazenamento'];

    final body = switch (_selectedIndex) {
      0 => _buildLibraryTab(textTheme),
      1 => _buildAccountsTab(textTheme),
      _ => _buildStorageTab(textTheme),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sincronização em fila com sync_state.json.'),
                ),
              );
            },
            icon: const Icon(Symbols.sync_rounded),
            tooltip: 'Sincronizar agora',
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AuraMiniPlayer(
            item: _currentItem,
            isPlaying: _isPlaying,
            progress: _progress,
            onTogglePlay: () => setState(() => _isPlaying = !_isPlaying),
            onOpenPlayer: _openPlayerSheet,
          ),
          NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Symbols.library_music_rounded),
                label: 'Biblioteca',
              ),
              NavigationDestination(
                icon: Icon(Symbols.switch_account_rounded),
                label: 'Contas',
              ),
              NavigationDestination(
                icon: Icon(Symbols.hard_drive_rounded),
                label: 'Armazenamento',
              ),
            ],
          ),
        ],
      ),
    );
  }
}