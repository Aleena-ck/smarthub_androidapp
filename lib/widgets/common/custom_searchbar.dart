// lib/widgets/custom_searchbar.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../providers/workspace_provider.dart';
import '../../themes/app_colors.dart';
import '../glass/glass_card.dart';

class CustomSearchBar extends StatefulWidget {
  const CustomSearchBar({super.key});

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> {
  final TextEditingController _controller = TextEditingController();
  bool _isSearching = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final workspaceProvider = Provider.of<WorkspaceProvider>(context, listen: false);
      final currentWorkspace = workspaceProvider.currentWorkspace;
      
      final localResults = appState.workspaceItems.where((item) =>
        item.title.toLowerCase().contains(query.toLowerCase()) ||
        item.subtitle.toLowerCase().contains(query.toLowerCase())
      ).toList();

      setState(() => _isLoading = false);

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'Search Results for "$query"',
            style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
          ),
          content: localResults.isEmpty
              ? SizedBox(
                  height: 100,
                  child: Center(
                    child: Text(
                      'No results found in ${currentWorkspace?.name ?? "General"}',
                      style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                    ),
                  ),
                )
              : SizedBox(
                  height: 400,
                  width: double.maxFinite,
                  child: ListView.builder(
                    itemCount: localResults.length,
                    itemBuilder: (context, index) {
                      final item = localResults[index];
                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.aiCyan.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(item.icon, color: AppColors.aiCyan, size: 24),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                        ),
                        subtitle: Text(
                          item.subtitle,
                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/workspace');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Opening: ${item.title}')),
                          );
                        },
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Search failed. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondaryText = Theme.of(context).textTheme.bodyMedium?.color;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return GestureDetector(
      onTap: () => setState(() => _isSearching = true),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: _isSearching
            ? Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      style: TextStyle(color: textColor),
                      decoration: const InputDecoration(
                        hintText: "Search...",
                        border: InputBorder.none,
                      ),
                      onSubmitted: _performSearch,
                    ),
                  ),
                  if (_isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () => _performSearch(_controller.text),
                    ),
                ],
              )
            : Row(
                children: [
                  Icon(Icons.search_rounded, color: secondaryText),
                  const SizedBox(width: 12),
                  Text(
                    "Search files, tasks, notes...",
                    style: TextStyle(color: secondaryText, fontSize: 15),
                  ),
                ],
              ),
      ),
    );
  }
}