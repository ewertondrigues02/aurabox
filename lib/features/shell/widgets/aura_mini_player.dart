import 'package:aurabox/core/media_naming/media_naming_engine.dart';
import 'package:aurabox/core/theme/aura_colors.dart';
import 'package:aurabox/features/shell/aura_media_item.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

class AuraMiniPlayer extends StatelessWidget {
  final AuraMediaItem item;
  final bool isPlaying;
  final double progress;
  final VoidCallback onTogglePlay;
  final VoidCallback onOpenPlayer;

  const AuraMiniPlayer({
    super.key,
    required this.item,
    required this.isPlaying,
    required this.progress,
    required this.onTogglePlay,
    required this.onOpenPlayer,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final clampedProgress = progress.clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: AuraColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onOpenPlayer,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AuraColors.accentSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AuraColors.border),
                      ),
                      child: Icon(
                        item.kind == MediaKind.video
                            ? Symbols.smart_display_rounded
                            : Symbols.album_rounded,
                        color: AuraColors.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.title,
                            style: textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.scope.folderName} • ${item.extension.toUpperCase()}',
                            style: textTheme.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onTogglePlay,
                      icon: Icon(
                        isPlaying
                            ? Symbols.pause_rounded
                            : Symbols.play_arrow_rounded,
                      ),
                      tooltip: isPlaying ? 'Pausar' : 'Reproduzir',
                    ),
                    IconButton(
                      onPressed: onOpenPlayer,
                      icon: const Icon(Symbols.open_in_full_rounded),
                      tooltip: 'Abrir player',
                    ),
                  ],
                ),
              ),
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(14),
                ),
                child: LinearProgressIndicator(
                  value: clampedProgress,
                  minHeight: 2.5,
                  backgroundColor: AuraColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AuraColors.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}