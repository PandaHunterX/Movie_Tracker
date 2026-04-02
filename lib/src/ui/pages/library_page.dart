import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/track_status.dart';
import '../../models/tracked_item.dart';
import '../../state/library_controller.dart';
import '../widgets/media_tiles.dart';
import 'item_detail_page.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TabBar(
              tabs: TrackStatus.values
                  .map((status) => Tab(text: status.label))
                  .toList(),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TabBarView(
              children: TrackStatus.values
                  .map((status) => _StatusGrid(status: status))
                  .toList(),
            ),
          ),
        ],
      ),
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

class _StatusGrid extends StatelessWidget {
  const _StatusGrid({required this.status});

  final TrackStatus status;

  @override
  Widget build(BuildContext context) {
    return Consumer<LibraryController>(
      builder: (context, controller, _) {
        if (controller.isInitializing) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = controller.itemsByStatus(status);
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No ${status.label.toLowerCase()} items yet.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final width = MediaQuery.of(context).size.width;
        final crossAxisCount = width >= 1200
            ? 7
            : width >= 900
                ? 6
                : width >= 700
                    ? 5
                    : width >= 560
                        ? 4
                        : 3;

        const horizontalPadding = 32.0;
        const crossSpacing = 10.0;
        const mainSpacing = 12.0;

        final itemWidth =
            (width - horizontalPadding - (crossAxisCount - 1) * crossSpacing) /
                crossAxisCount;
        final mainAxisExtent = (itemWidth * 1.48) + 78;

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: mainSpacing,
            crossAxisSpacing: crossSpacing,
            mainAxisExtent: mainAxisExtent,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];

            return TrackedPosterCard(
              item: item,
              progressLabel: controller.progressLabel(item),
              onTap: () => LibraryPage.openDetails(context, item.id),
              onRemove: () => LibraryPage.confirmAndRemove(
                context,
                controller,
                item,
              ),
            );
          },
        );
      },
    );
  }
}
