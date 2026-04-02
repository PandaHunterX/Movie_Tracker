import 'package:flutter/material.dart';

import '../../models/item_feedback.dart';
import '../../models/search_result.dart';
import '../../models/tracked_item.dart';
import '../app_theme.dart';

class PosterThumb extends StatelessWidget {
  const PosterThumb({
    super.key,
    required this.posterUrl,
    this.width = 64,
    this.height = 96,
    this.radius = 12,
  });

  final String posterUrl;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (posterUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(Icons.movie_outlined, color: AppColors.textMuted),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        posterUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: width,
            height: height,
            color: AppColors.background,
            child: const Icon(Icons.broken_image_outlined),
          );
        },
      ),
    );
  }
}

class TrackedPosterCard extends StatelessWidget {
  const TrackedPosterCard({
    super.key,
    required this.item,
    required this.progressLabel,
    required this.onTap,
    this.onRemove,
    this.width,
  });

  final TrackedItem item;
  final String progressLabel;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final double? width;

  @override
  Widget build(BuildContext context) {
    if (width != null) {
      return _buildCard(context, width!);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        var resolvedWidth = constraints.maxWidth;
        if (!resolvedWidth.isFinite || resolvedWidth <= 0) {
          resolvedWidth = 140;
        }
        return _buildCard(context, resolvedWidth);
      },
    );
  }

  Widget _buildCard(BuildContext context, double cardWidth) {
    final posterHeight = cardWidth * 1.48;

    return SizedBox(
      width: cardWidth,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: <Widget>[
                PosterThumb(
                  posterUrl: item.posterUrl,
                  width: cardWidth,
                  height: posterHeight,
                  radius: 14,
                ),
                if (item.feedback == ItemFeedback.liked)
                  const Positioned(
                    top: 8,
                    left: 8,
                    child: _LikedHeartBadge(),
                  ),
                if (onRemove != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _OverlayIconButton(
                      icon: Icons.close,
                      tooltip: 'Remove',
                      onTap: onRemove!,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 2),
            Text(
              item.releaseYear?.toString() ?? 'Year unknown',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 2),
            Text(
              progressLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _LikedHeartBadge extends StatelessWidget {
  const _LikedHeartBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Icon(
        Icons.favorite,
        size: 14,
        color: AppColors.accentStrong,
      ),
    );
  }
}

class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.55),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class SearchResultCard extends StatelessWidget {
  const SearchResultCard({
    super.key,
    required this.result,
    required this.isAdded,
    required this.isBusy,
    required this.onAdd,
    required this.onTap,
  });

  final SearchResultItem result;
  final bool isAdded;
  final bool isBusy;
  final VoidCallback onAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              PosterThumb(posterUrl: result.posterUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      result.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Text(
                          result.releaseYear?.toString() ?? 'Year unknown',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: AppColors.accent.withOpacity(0.2),
                          ),
                          child: Text(
                            result.type.label,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.overview.isEmpty
                          ? 'No overview available.'
                          : result.overview,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              isAdded
                  ? const Icon(Icons.check_circle,
                      color: AppColors.accentStrong)
                  : IconButton.filledTonal(
                      onPressed: isBusy ? null : onAdd,
                      icon: isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
