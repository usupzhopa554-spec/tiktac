import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const videoUrls = [
  'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
  'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
];

const likeColors = [
  Colors.red,
  Colors.pink,
  Colors.orange,
  Colors.yellow,
  Colors.green,
  Colors.cyan,
  Colors.purple,
];
const likeIcons = [Icons.favorite, Icons.local_fire_department, Icons.star];

class Store extends ChangeNotifier {
  late SharedPreferences _p;
  int colorIdx = 0;
  int iconIdx = 0;
  bool ghost = false;
  bool repostMod = true;
  bool messagesMod = true;
  final Set<int> viewed = {};
  final Set<int> liked = {};
  final Map<int, int> reposts = {};
  final Map<String, List<String>> chats = {'Аня': [], 'Макс': [], 'Лера': []};

  Color get likeColor => likeColors[colorIdx];
  IconData get likeIcon => likeIcons[iconIdx];

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    colorIdx = _p.getInt('colorIdx') ?? 0;
    iconIdx = _p.getInt('iconIdx') ?? 0;
    ghost = _p.getBool('ghost') ?? false;
    repostMod = _p.getBool('repostMod') ?? true;
    messagesMod = _p.getBool('messagesMod') ?? true;
  }

  void setColor(int i) {
    colorIdx = i;
    _p.setInt('colorIdx', i);
    notifyListeners();
  }

  void setIcon(int i) {
    iconIdx = i;
    _p.setInt('iconIdx', i);
    notifyListeners();
  }

  void setGhost(bool v) {
    ghost = v;
    _p.setBool('ghost', v);
    notifyListeners();
  }

  void setRepostMod(bool v) {
    repostMod = v;
    _p.setBool('repostMod', v);
    notifyListeners();
  }

  void setMessagesMod(bool v) {
    messagesMod = v;
    _p.setBool('messagesMod', v);
    notifyListeners();
  }

  void toggleLike(int i) {
    if (!liked.remove(i)) liked.add(i);
    notifyListeners();
  }

  void repost(int i, String friend) {
    reposts[i] = (reposts[i] ?? 0) + 1;
    chats[friend]!.add('🔁 Репост видео #${i + 1}');
    notifyListeners();
  }

  void send(String friend, String text) {
    chats[friend]!.add(text);
    notifyListeners();
  }
}

final store = Store();

void main() => runApp(const TTModApp());

class TTModApp extends StatelessWidget {
  const TTModApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'TikTac',
        theme: ThemeData.dark(useMaterial3: true),
        home: const Loader(),
      );
}

class Loader extends StatefulWidget {
  const Loader({super.key});
  @override
  State<Loader> createState() => _LoaderState();
}

class _LoaderState extends State<Loader> {
  bool ready = false;
  @override
  void initState() {
    super.initState();
    store.load().then((_) {
      if (mounted) setState(() => ready = true);
    });
  }

  @override
  Widget build(BuildContext context) => ready
      ? const Home()
      : const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    const pages = [Feed(), MessagesPage(), ModsPage()];
    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Лента'),
          NavigationDestination(icon: Icon(Icons.chat), label: 'Сообщения'),
          NavigationDestination(icon: Icon(Icons.extension), label: 'Моды'),
        ],
      ),
    );
  }
}

class Feed extends StatelessWidget {
  const Feed({super.key});
  @override
  Widget build(BuildContext context) => PageView.builder(
        scrollDirection: Axis.vertical,
        itemBuilder: (c, i) => VideoPage(index: i),
      );
}

class VideoPage extends StatefulWidget {
  final int index;
  const VideoPage({super.key, required this.index});
  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  late VideoPlayerController ctrl;

  @override
  void initState() {
    super.initState();
    if (!store.ghost) store.viewed.add(widget.index);
    ctrl = VideoPlayerController.networkUrl(
        Uri.parse(videoUrls[widget.index % videoUrls.length]));
    ctrl.initialize().then((_) {
      if (!mounted) return;
      ctrl.setLooping(true);
      ctrl.play();
      setState(() {});
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void openRepost() {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Отправить репост', style: TextStyle(fontSize: 18)),
            ),
            for (final name in store.chats.keys)
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(name),
                onTap: () {
                  store.repost(widget.index, name);
                  Navigator.pop(c);
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Репост отправлен: $name')));
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final liked = store.liked.contains(widget.index);
        final v = ctrl.value;
        return GestureDetector(
          onTap: () => setState(() {
            v.isPlaying ? ctrl.pause() : ctrl.play();
          }),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: Colors.black),
              if (v.isInitialized)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: v.size.width,
                    height: v.size.height,
                    child: VideoPlayer(ctrl),
                  ),
                )
              else
                const Center(child: CircularProgressIndicator()),
              Positioned(
                top: 40,
                left: 16,
                child: Text(
                  store.ghost
                      ? '👻 Режим призрака'
                      : (store.viewed.contains(widget.index)
                          ? '👁 Просмотрено'
                          : ''),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 24,
                child: Text('@user${widget.index + 1}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Positioned(
                right: 12,
                bottom: 80,
                child: Column(
                  children: [
                    IconButton(
                      iconSize: 42,
                      icon: Icon(store.likeIcon,
                          color: liked ? store.likeColor : Colors.white),
                      onPressed: () => store.toggleLike(widget.index),
                    ),
                    Text(liked ? '1' : '0'),
                    if (store.repostMod) ...[
                      const SizedBox(height: 16),
                      IconButton(
                        iconSize: 40,
                        icon: const Icon(Icons.share),
                        onPressed: openRepost,
                      ),
                      Text('${store.reposts[widget.index] ?? 0}'),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!store.messagesMod) {
          return const Scaffold(
              body: Center(child: Text('Мод сообщений выключен')));
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Сообщения')),
          body: ListView(
            children: [
              for (final e in store.chats.entries)
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(e.key),
                  subtitle: Text(e.value.isEmpty ? 'Нет сообщений' : e.value.last),
                  trailing: Text(store.ghost ? '👻' : 'в сети'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ChatPage(name: e.key)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class ChatPage extends StatefulWidget {
  final String name;
  const ChatPage({super.key, required this.name});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final msgs = store.chats[widget.name]!;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.name),
                Text(store.ghost ? 'скрыт 👻' : 'в сети',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final m in msgs)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blueGrey,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(m),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          decoration: const InputDecoration(
                              hintText: 'Сообщение', border: OutlineInputBorder()),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: () {
                          final t = input.text.trim();
                          if (t.isEmpty) return;
                          store.send(widget.name, t);
                          input.clear();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ModsPage extends StatelessWidget {
  const ModsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Моды')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Цвет лайка', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                for (int i = 0; i < likeColors.length; i++)
                  GestureDetector(
                    onTap: () => store.setColor(i),
                    child: CircleAvatar(
                      backgroundColor: likeColors[i],
                      radius: 18,
                      child: store.colorIdx == i
                          ? const Icon(Icons.check, color: Colors.black)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Иконка лайка', style: TextStyle(fontSize: 16)),
            Row(
              children: [
                for (int i = 0; i < likeIcons.length; i++)
                  IconButton(
                    iconSize: 36,
                    icon: Icon(likeIcons[i],
                        color: store.iconIdx == i
                            ? store.likeColor
                            : Colors.white54),
                    onPressed: () => store.setIcon(i),
                  ),
              ],
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Режим призрака 👻'),
              subtitle: const Text(
                  'Без отметки просмотра, статус в сети скрыт'),
              value: store.ghost,
              onChanged: store.setGhost,
            ),
            SwitchListTile(
              title: const Text('Мод репостов'),
              value: store.repostMod,
              onChanged: store.setRepostMod,
            ),
            SwitchListTile(
              title: const Text('Мод сообщений'),
              value: store.messagesMod,
              onChanged: store.setMessagesMod,
            ),
          ],
        ),
      ),
    );
  }
}
