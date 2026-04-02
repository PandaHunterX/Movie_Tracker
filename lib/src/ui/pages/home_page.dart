import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/tracked_item.dart';
import '../../state/library_controller.dart';
import '../widgets/media_tiles.dart';
import 'item_detail_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LibraryController>(
      builder: (context, controller, _) {
        if (controller.isInitializing) {
          return const Center(child: CircularProgressIndicator());
        }

        final recentItems = controller.recentlyTracked;
        final continueItems = controller.continueWatching;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: <Widget>[
            _PosterStripSection(
              title: 'Recently Tracked',
              emptyMessage:
                  'Your library is empty. Search and add movies or TV shows to start tracking.',
              items: recentItems,
              controller: controller,
            ),
            const SizedBox(height: 20),
            _PosterStripSection(
              title: 'Continue Watching',
              emptyMessage:
                  'Shows marked as Watching appear here so you can continue episode progress.',
              items: continueItems,
              controller: controller,
            ),
          ],
        );
      },
    );
  }

  static void openDetails(BuildContext context, String itemId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailPage(itemId: itemId),
      ),
    );
  }

  static Future<void> confirmAndRemove(
    BuildContext context,
    LibraryController controller,
    TrackedItem item,
  ) async {
    final shouldRemove = await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Remove from library?'),
              content:
                  Text('"${item.title}" will be removed from your tracker.'),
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

    if (!shouldRemove || !context.mounted) {
      return;
    }

    await controller.removeItem(item.id);
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${item.title} removed.')),
    );
  }
}

class _PosterStripSection extends StatelessWidget {
  const _PosterStripSection({
    required this.title,
    required this.emptyMessage,
    required this.items,
    required this.controller,
  });

  final String title;
  final String emptyMessage;
  final List<TrackedItem> items;
  final LibraryController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        if (items.isEmpty)
          _EmptyStateCard(message: emptyMessage)
        else
          SizedBox(
            height: 300,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return TrackedPosterCard(
                  item: item,
                  width: 142,
                  progressLabel: controller.progressLabel(item),
                  onTap: () => HomePage.openDetails(context, item.id),
                  onRemove: () => HomePage.confirmAndRemove(
                    context,
                    controller,
                    item,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
