import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';
import 'services/stream_resolver.dart';
import 'services/ytmusic_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LimusicApp());
}

class LimusicApp extends StatelessWidget {
  const LimusicApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Limusic', debugShowCheckedModeBanner: false, theme: ThemeData.dark(useMaterial3: true), home: const HomeShell());
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final AudioPlayer _player = AudioPlayer();
  final YtMusicService _ytMusic = YtMusicService();
  final StreamResolver _resolver = StreamResolver();
  final TextEditingController _searchController = TextEditingController();
  int _tabIndex = 1;
  bool _isSearching = false;
  bool _isLoadingStream = false;
  String? _searchError;
  String? _playerError;
  List<TrackItem> _searchResults = const [];
  TrackItem? _currentTrack;

  Future<void> _runSearch() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) return;
    setState(() { _isSearching = true; _searchError = null; });
    try {
      final r = await _ytMusic.searchSongs(q);
      if (!mounted) return;
      setState(() { _searchResults = r; _isSearching = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _searchError = e.toString(); _isSearching = false; });
    }
  }

  Future<void> _playTrack(TrackItem track) async {
    setState(() { _currentTrack = track; _isLoadingStream = true; _playerError = null; });
    try {
      final url = await _resolver.resolveAudioUrl(track.videoId);
      await _player.setUrl(url);
      if (!mounted) return;
      setState(() => _isLoadingStream = false);
      await _player.play();
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoadingStream = false; _playerError = e.toString(); });
    }
  }

  @override
  void dispose() { _searchController.dispose(); _player.dispose(); super.dispose(); }

  Widget _buildSearchTab() {
    return Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        Expanded(child: TextField(controller: _searchController, textInputAction: TextInputAction.search, onSubmitted: (_) => _runSearch(), decoration: const InputDecoration(hintText: 'Search songs or artists...', border: OutlineInputBorder(), prefixIcon: Icon(Icons.search)))),
        const SizedBox(width: 8),
        FilledButton(onPressed: _isSearching ? null : _runSearch, child: const Text('Go')),
      ])),
      if (_isSearching) const Expanded(child: Center(child: CircularProgressIndicator()))
      else if (_searchError != null) Expanded(child: Center(child: Text(_searchError!)))
      else if (_searchResults.isEmpty) const Expanded(child: Center(child: Text('Type a song name and tap Go')))
      else Expanded(child: ListView.builder(itemCount: _searchResults.length, itemBuilder: (context, i) {
        final t = _searchResults[i];
        return ListTile(
          leading: t.thumbnailUrl.isNotEmpty ? ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.network(t.thumbnailUrl, width: 48, height: 48, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.music_note))) : const Icon(Icons.music_note),
          title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.play_arrow),
          onTap: () => _playTrack(t),
        );
      })),
    ]);
  }

  Widget _buildMiniPlayer() {
    if (_currentTrack == null) return const SizedBox.shrink();
    return StreamBuilder<PlayerState>(stream: _player.playerStateStream, builder: (context, snap) {
      final playing = snap.data?.playing ?? false;
      return Container(color: Colors.grey.shade900, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(children: [
        const Icon(Icons.graphic_eq),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(_currentTrack!.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(_playerError ?? _currentTrack!.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
        ])),
        if (_isLoadingStream) const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)) else IconButton(icon: Icon(playing ? Icons.pause : Icons.play_arrow), onPressed: () => playing ? _player.pause() : _player.play()),
      ]));
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [const Center(child: Text('Home Feed')), _buildSearchTab(), const Center(child: Text('Library'))];
    return Scaffold(appBar: AppBar(title: const Text('Limusic iOS')), body: Column(children: [Expanded(child: pages[_tabIndex]), _buildMiniPlayer()]), bottomNavigationBar: NavigationBar(selectedIndex: _tabIndex, onDestinationSelected: (i) => setState(() => _tabIndex = i), destinations: const [NavigationDestination(icon: Icon(Icons.home), label: 'Home'), NavigationDestination(icon: Icon(Icons.search), label: 'Search'), NavigationDestination(icon: Icon(Icons.library_music), label: 'Library')]));
  }
}