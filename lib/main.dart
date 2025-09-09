import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _lastViewedSportKey = 'last_viewed_sport';

class Sport {
  final int id;
  final String name;
  final String description;
  final String image;
  final String popularity;

  Sport({
    required this.id,
    required this.name,
    required this.description,
    required this.image,
    required this.popularity,
  });

  factory Sport.fromJson(Map<String, dynamic> json) {
    return Sport(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      image: json['image'],
      popularity: json['popularity'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'image': image,
      'popularity': popularity,
    };
  }
}

class AppRoutes {
  static const String sportList = '/';
  static const String sportDetail = '/details';

  static Map<String, WidgetBuilder> get routes {
    return {
      sportList: (context) => const SportListScreen(),
      sportDetail: (context) => const SportDetailScreen(),
    };
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Favorite Sports App',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      routes: AppRoutes.routes,
      initialRoute: AppRoutes.sportList,
    );
  }
}

class SportListScreen extends StatefulWidget {
  const SportListScreen({super.key});

  @override
  State<SportListScreen> createState() => _SportListScreenState();
}

class _SportListScreenState extends State<SportListScreen> {
  late Future<List<Sport>> _sportsFuture;
  Sport? _lastViewedSport;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    _sportsFuture = _loadSports();
    _loadLastViewed();
  }

  Future<List<Sport>> _loadSports() async {
    final String jsonString = await rootBundle.loadString(
      'assets/data/sports.json',
    );
    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((json) => Sport.fromJson(json)).toList();
  }

  Future<void> _loadLastViewed() async {
    final prefs = await SharedPreferences.getInstance();
    final String? sportJson = prefs.getString(_lastViewedSportKey);
    if (sportJson != null) {
      setState(() {
        _lastViewedSport = Sport.fromJson(json.decode(sportJson));
      });
    }
  }

  Future<void> _saveLastViewed(Sport sport) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastViewedSportKey, json.encode(sport.toJson()));
  }

  void _onSportTapped(Sport sport) {
    _saveLastViewed(sport).then((_) {
      _loadLastViewed();
      Navigator.pushNamed(context, AppRoutes.sportDetail, arguments: sport);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lista de Esportes')),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Último esporte visto',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            LastViewedCard(sport: _lastViewedSport),
            const SizedBox(height: 16),
            const Text(
              'Todos os esportes',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Sport>>(
                future: _sportsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Erro ao carregar esportes: ${snapshot.error}',
                      ),
                    );
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                      child: Text('Nenhum esporte encontrado.'),
                    );
                  }

                  final sports = snapshot.data!;
                  return ListView.builder(
                    itemCount: sports.length,
                    itemBuilder: (context, index) {
                      final sport = sports[index];
                      return GestureDetector(
                        onTap: () => _onSportTapped(sport),
                        child: SportCard(sport: sport),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SportDetailScreen extends StatelessWidget {
  const SportDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sport = ModalRoute.of(context)!.settings.arguments as Sport;

    return Scaffold(
      appBar: AppBar(title: Text(sport.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              sport.image,
              height: 200,
              width: 200,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.sports, size: 200),
            ),
            const SizedBox(height: 24),
            Text(
              sport.name,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              sport.description,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 24),
            Chip(
              label: Text(
                'Popularidade: ${sport.popularity}',
                style: const TextStyle(fontSize: 16),
              ),
              backgroundColor: Colors.deepPurple.shade100,
            ),
          ],
        ),
      ),
    );
  }
}

class LastViewedCard extends StatelessWidget {
  final Sport? sport;
  const LastViewedCard({super.key, this.sport});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: sport == null
            ? const Center(
                child: Text('Nenhum esporte visualizado recentemente.'),
              )
            : Row(
                children: [
                  Image.asset(
                    sport!.image,
                    width: 40,
                    height: 40,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.hide_image),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      sport!.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class SportCard extends StatelessWidget {
  final Sport sport;
  const SportCard({super.key, required this.sport});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Image.asset(
              sport.image,
              width: 60,
              height: 60,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.image_not_supported, size: 60),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sport.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sport.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
