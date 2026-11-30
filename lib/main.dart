import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

class Song {
  final String id;
  final String title;
  final String artist;
  final String streamUrl;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.streamUrl,
  });
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LimusicApp());
}

class LimusicApp extends StatelessWidget {
  const LimusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Limusic',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final AudioPlayer _player = AudioPlayer();
  int _tabIndex = 0;
  Song? _currentSong;

  final List<Song> _songs = const [
    Song(
      id: '1',
      title: 'Sample Test Audio',
      artist: 'SoundHelix',
      streamUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    ),
    Song(
      id: '2',
      title: 'Second Test Track',
      artist: 'SoundHelix',
      streamUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    ),
  ];

  Future<void> _playSong(Song song) async {
    setState(() => _currentSong = song);
    await _player.setUrl(song.streamUrl);
    await _player.play();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      ListView.builder(
        itemCount: _songs.length,
        itemBuilder: (context, index) {
          final song = _songs[index];
          return ListTile(
            leading: const Icon(Icons.music_note),
            title: Text(song.title),
            subtitle: Text(song.artist),
            trailing: const Icon(Icons.play_circle_fill),
            onTap: () => _playSong(song),
          );
        },
      ),
      const Center(child: Text('Search (Next Feature)')),
      const Center(child: Text('Library (Next Feature)')),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Limusic iOS')),
      body: Column(
        children: [
          Expanded(child: pages[_tabIndex]),
          if (_currentSong != null)
            StreamBuilder<PlayerState>(
              stream: _player.playerStateStream,
              builder: (context, snapshot) {
                final playing = snapshot.data?.playing ?? false;
                return Container(
                  color: Colors.grey.shade900,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.graphic_eq),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_currentSong!.title} — ${_currentSong!.artist}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                        onPressed: () => playing ? _player.pause() : _player.play(),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.library_music), label: 'Library'),
        ],
      ),
    );
  }
}
