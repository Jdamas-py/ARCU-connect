import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'club_details_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  
  List<dynamic> _clubs = [];
  List<dynamic> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final clubs = await ApiService.getClubs();
      final events = await ApiService.getEvents();
      setState(() {
        _clubs = clubs;
        _events = events;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _getFilteredResults() {
    if (_query.isEmpty) return [];
    
    final results = <Map<String, dynamic>>[];
    final queryLower = _query.toLowerCase();

    // Search clubs
    for (final club in _clubs) {
      final name = (club['name'] ?? '').toString().toLowerCase();
      final description = (club['description'] ?? '').toString().toLowerCase();
      if (name.contains(queryLower) || description.contains(queryLower)) {
        results.add({
          'type': 'club',
          'data': club,
          'name': club['name'] ?? 'Unknown Club',
          'subtitle': club['description'] ?? '',
        });
      }
    }
    
    // Search events
    for (final event in _events) {
      final title = (event['title'] ?? '').toString().toLowerCase();
      final description = (event['description'] ?? '').toString().toLowerCase();
      if (title.contains(queryLower) || description.contains(queryLower)) {
        results.add({
          'type': 'event',
          'data': event,
          'name': event['title'] ?? 'Unknown Event',
          'subtitle': event['event_date'] ?? event['description'] ?? '',
        });
      }
    }
    
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final results = _getFilteredResults();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
        backgroundColor: const Color(0xFF911C2C),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: isDark ? Colors.grey[900] : Colors.grey[50],
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Search clubs or events...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF911C2C)),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark ? Colors.grey[800] : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF911C2C), width: 2),
                ),
              ),
              onChanged: (value) => setState(() => _query = value),
              autofocus: true,
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF911C2C)))
                : _query.isEmpty
                    ? _buildEmptyState(isDark)
                    : results.isEmpty
                        ? _buildNoResults(isDark)
                        : _buildResultsList(results, isDark),
          ),
        ],
      ),
    );
  }


  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Search for clubs or events',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Type to start searching',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No results for "$_query"',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Try a different search term',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsList(List<Map<String, dynamic>> results, bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];
        final isClub = item['type'] == 'club';
        
        return ListTile(
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isClub 
                  ? const Color(0xFF911C2C).withOpacity(0.1)
                  : Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isClub ? Icons.groups : Icons.event,
              color: isClub ? const Color(0xFF911C2C) : Colors.orange,
            ),
          ),
          title: Text(
            item['name'],
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            item['subtitle'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isClub 
                  ? const Color(0xFF911C2C).withOpacity(0.1)
                  : Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isClub ? 'Club' : 'Event',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isClub ? const Color(0xFF911C2C) : Colors.orange,
              ),
            ),
          ),
          onTap: () {
            if (isClub) {
              final club = item['data'];
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClubDetailsPage(
                    clubId: club['id'] ?? 0,
                    clubName: club['name'] ?? 'Club',
                    clubDescription: club['description'] ?? '',
                  ),
                ),
              );
            } else {
              // For events, just show a snackbar for now
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Event: ${item['name']}')),
              );
            }
          },
        );
      },
    );
  }
}
