import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/item_feedback.dart';
import '../../models/track_status.dart';
import '../../state/library_controller.dart';
import '../widgets/media_tiles.dart';

class ItemDetailPage extends StatelessWidget {
  const ItemDetailPage({
    super.key,
    required this.itemId,
  });

  final String itemId;

  @override
  Widget build(BuildContext context) {
    return Consumer<LibraryController>(
      builder: (context, controller, _) {
        final item = controller.findById(itemId);
        if (item == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Item')),
            body:
                const Center(child: Text('This item is no longer in library.')),
          );
        }

        return Scaffold(
          appBar: AppBar(title: Text(item.title)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PosterThumb(
                    posterUrl: item.posterUrl,
                    width: 96,
                    height: 144,
                    radius: 14,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.releaseYear?.toString() ?? 'Year unknown',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.type.label,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          item.feedback == ItemFeedback.none
                              ? 'No preference yet'
                              : 'Preference: ${item.feedback.label}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (item.overview.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  item.overview,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Status',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TrackStatus.values.map((status) {
                  return ChoiceChip(
                    label: Text(status.label),
                    selected: item.status == status,
                    onSelected: (_) {
                      controller.updateStatus(item.id, status);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Text(
                'Like / Dislike',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    avatar: const Icon(Icons.thumb_up_alt_outlined, size: 16),
                    label: const Text('Like'),
                    selected: item.feedback == ItemFeedback.liked,
                    onSelected: (_) {
                      controller.updateFeedback(item.id, ItemFeedback.liked);
                    },
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.thumb_down_alt_outlined, size: 16),
                    label: const Text('Dislike'),
                    selected: item.feedback == ItemFeedback.disliked,
                    onSelected: (_) {
                      controller.updateFeedback(item.id, ItemFeedback.disliked);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (item.isShow) ...<Widget>[
                Text(
                  'Episode Progress',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(controller.progressLabel(item)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: item.progress.clamp(0.0, 1.0).toDouble(),
                    minHeight: 9,
                  ),
                ),
                const SizedBox(height: 14),
                if (item.seasons.isEmpty)
                  const Text(
                    'No seasons available for this show right now.',
                  )
                else
                  ...item.seasons.map(
                    (season) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ExpansionTile(
                          title: Text(season.name),
                          subtitle: Text(
                            '${season.watchedEpisodes}/${season.totalEpisodes} watched',
                          ),
                          children: season.episodes.map((episode) {
                            return CheckboxListTile(
                              dense: true,
                              value: episode.watched,
                              onChanged: (checked) {
                                controller.toggleEpisodeWatched(
                                  itemId: item.id,
                                  seasonNumber: episode.seasonNumber,
                                  episodeNumber: episode.episodeNumber,
                                  watched: checked ?? false,
                                );
                              },
                              title: Text(
                                'E${episode.episodeNumber} - ${episode.name}',
                              ),
                              subtitle: episode.airDate == null
                                  ? null
                                  : Text(episode.airDate!),
                              controlAffinity: ListTileControlAffinity.leading,
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
              ] else ...<Widget>[
                Text(
                  'Movies are tracked by status only (Planned, Watching, Completed).',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 26),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final shouldRemove =
                      await _confirmRemoval(context, item.title);
                  if (!shouldRemove || !context.mounted) {
                    return;
                  }

                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  await controller.removeItem(item.id);
                  if (!context.mounted) {
                    return;
                  }

                  navigator.pop();
                  messenger.showSnackBar(
                    SnackBar(content: Text('${item.title} removed.')),
                  );
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove From Library'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _confirmRemoval(BuildContext context, String title) async {
    final shouldRemove = await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Remove from library?'),
              content: Text('"$title" will be removed from your tracker.'),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Remove'),
                ),
              ],
            );
          },
        ) ??
        false;

    return shouldRemove;
  }
}
