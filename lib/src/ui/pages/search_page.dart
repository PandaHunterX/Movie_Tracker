import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/library_controller.dart';
import '../widgets/media_tiles.dart';
import 'item_detail_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _queryController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LibraryController>(
      builder: (context, controller, _) {
        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TextField(
                controller: _queryController,
                textInputAction: TextInputAction.search,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search movies or TV shows',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _queryController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
            if (!controller.apiConfigured)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: _InfoCard(
                  message:
                      'OMDb API key is required for search. Run with --dart-define=OMDB_API_KEY=your_key',
                ),
              ),
            if (controller.errorMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: _InfoCard(message: controller.errorMessage!),
              ),
            const SizedBox(height: 10),
            Expanded(
              child: _buildBody(context, controller),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, LibraryController controller) {
    if (controller.searchQuery.trim().isEmpty) {
      return const _CenterMessage(
        message: 'Search and add titles to your personal tracker.',
      );
    }

    if (controller.isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.searchResults.isEmpty) {
      return const _CenterMessage(message: 'No results found for this search.');
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: controller.searchResults.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final result = controller.searchResults[index];
        final isAdded = controller.isTracked(result.id);

        return SearchResultCard(
          result: result,
          isAdded: isAdded,
          isBusy: controller.isBusyResult(result.id),
          onAdd: () async {
            final messenger = ScaffoldMessenger.of(context);
            await controller.addFromSearch(result);
            if (!mounted) {
              return;
            }
            if (controller.isTracked(result.id)) {
              messenger.showSnackBar(
                SnackBar(content: Text('${result.title} added to library.')),
              );
            }
          },
          onTap: () {
            if (!isAdded) {
              return;
            }
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ItemDetailPage(itemId: result.id),
              ),
            );
          },
        );
      },
    );
  }

  void _onSearchChanged(String value) {
    setState(() {});

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) {
        return;
      }
      context.read<LibraryController>().search(value);
    });
  }

  void _clearSearch() {
    _queryController.clear();
    context.read<LibraryController>().clearSearch();
    setState(() {});
  }
}

class _CenterMessage extends StatelessWidget {
  const _CenterMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(message, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}
