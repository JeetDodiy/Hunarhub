import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../auth/splash_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _dio = ApiClient.createDio();
  final _searchController = TextEditingController();

  String _city = 'Rajkot';
  String _selectedCategory = 'All';
  List<dynamic> _categories = [];
  List<dynamic> _workers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    _city = prefs.getString('user_city') ?? 'Rajkot';
    await Future.wait([_fetchCategories(), _fetchWorkers()]);
  }

  Future<void> _fetchCategories() async {
    try {
      final res = await _dio.get('/categories/');
      setState(() => _categories = res.data);
    } catch (_) {}
  }

  Future<void> _fetchWorkers() async {
    setState(() => _isLoading = true);
    try {
      final res = await _dio.get(
        '/workers/',
        queryParameters: {
          'city': _city,
          if (_selectedCategory != 'All') 'category': _selectedCategory,
          if (_searchController.text.trim().isNotEmpty)
            'search': _searchController.text.trim(),
        },
      );
      setState(() => _workers = res.data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not reach Django server')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const SplashScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allCategories = [
      'All',
      ..._categories.map((c) => c['name'].toString()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.location_on, color: AppColors.richGold, size: 20),
            const SizedBox(width: 6),
            Text(
              _city,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchWorkers,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _searchController,
              onSubmitted: (_) => _fetchWorkers(),
              decoration: InputDecoration(
                hintText: 'Search plumber, electrician, AC repair...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.mutedSlate,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(
                    Icons.arrow_forward,
                    color: AppColors.obsidian,
                  ),
                  onPressed: _fetchWorkers,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: allCategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = allCategories[index];
                  final isSelected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => _selectedCategory = cat);
                      _fetchWorkers();
                    },
                    selectedColor: AppColors.obsidian,
                    backgroundColor: AppColors.pureWhite,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.pureWhite
                          : AppColors.obsidian,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.borderGray),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 48),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.obsidian),
                ),
              )
            else if (_workers.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 48),
                child: Center(
                  child: Text(
                    'No verified workers found in this category.',
                    style: TextStyle(color: AppColors.mutedSlate),
                  ),
                ),
              )
            else
              ..._workers.map((worker) => _buildWorkerCard(worker)),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerCard(Map<String, dynamic> worker) {
    final user = worker['user'] as Map<String, dynamic>;
    final skillLevel = (worker['skill_level'] ?? 'beginner')
        .toString()
        .toUpperCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.obsidian,
                  child: Text(
                    (user['full_name'] ?? 'W')[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.warmGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            user['full_name'] ?? 'Worker',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified,
                            color: Colors.blue,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${worker['category_name']} • ${worker['experience_years']} yrs exp',
                        style: const TextStyle(
                          color: AppColors.mutedSlate,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softGold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '★ ${worker['average_rating']} • $skillLevel',
                    style: const TextStyle(
                      color: AppColors.richGold,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  // Next vertical slice: Navigate to WorkerProfile & CreateRequest screen
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Selected ${user['full_name']} (${worker['category_name']})',
                      ),
                    ),
                  );
                },
                child: const Text('View & Book'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
