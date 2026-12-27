import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../bookings/bookings_screen.dart';
import '../profile/profile_screen.dart';
import '../workers/worker_profile_screen.dart';

/// Screen 1: HunarHub Customer Home & main 3-tab shell
/// (`Explore` | `Bookings` | `Profile`), styled strictly with
/// `design_system.md` tokens (`AppColors`, `AppSpacing`, `AppRadii`).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _dio = ApiClient.createDio();
  final _searchController = TextEditingController();

  int _currentTab = 0;
  String _city = 'Rajkot';
  String _selectedCategory = 'All';
  String _skillFilter = 'all';
  double _minRating = 0.0;
  List<dynamic> _categories = [];
  List<Map<String, dynamic>> _workers = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _city = prefs.getString('user_city') ?? 'Rajkot');
    await Future.wait([_fetchCategories(), _fetchWorkers()]);
  }

  Future<void> _fetchCategories() async {
    try {
      final res = await _dio.get('/categories/');
      if (!mounted) return;
      if (res.data is List) {
        setState(() => _categories = res.data as List);
      }
    } catch (_) {}
  }

  Future<void> _fetchWorkers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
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
      if (!mounted) return;
      if (res.data is List) {
        setState(() {
          _workers = (res.data as List)
              .whereType<Map<String, dynamic>>()
              .toList();
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not reach server at ${ApiClient.baseUrl}.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredWorkers {
    return _workers.where((worker) {
      final skill = (worker['skill_level'] ?? '').toString().toLowerCase();
      final rating =
          double.tryParse(worker['average_rating']?.toString() ?? '0') ?? 0.0;
      if (_skillFilter != 'all' && skill != _skillFilter) return false;
      if (rating < _minRating) return false;
      return true;
    }).toList();
  }

  Future<void> _changeCityDialog() async {
    final controller = TextEditingController(text: _city);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('Change City'),
        content: TextField(
          controller: controller,
          autofocus: true,
          cursorColor: AppColors.accent,
          decoration: const InputDecoration(
            hintText: 'Enter your city (e.g. Rajkot)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(88, 40),
              side: BorderSide.none,
            ),
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.isNotEmpty && updated != _city) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_city', updated);
      if (!mounted) return;
      setState(() => _city = updated);
      await _fetchWorkers();
    }
  }

  Future<void> _openFilterSheet() async {
    String tempSkill = _skillFilter;
    double tempRating = _minRating;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.xl * 1.5),
        ),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final textTheme = Theme.of(context).textTheme;
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filter Professionals', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                Text('Skill Level', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: ['all', 'beginner', 'intermediate', 'expert']
                      .map((level) {
                        final selected = tempSkill == level;
                        final label =
                            '${level[0].toUpperCase()}${level.substring(1)}';
                        return ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.accent,
                          backgroundColor: AppColors.surfaceDim,
                          labelStyle: textTheme.labelSmall?.copyWith(
                            color: selected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setModalState(() => tempSkill = level),
                        );
                      })
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Minimum Rating', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [0.0, 3.5, 4.0, 4.5].map((rating) {
                    final selected = tempRating == rating;
                    final label = rating == 0.0 ? 'Any' : '$rating+ ★';
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: AppColors.accent,
                      backgroundColor: AppColors.surfaceDim,
                      labelStyle: textTheme.labelSmall?.copyWith(
                        color: selected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) =>
                          setModalState(() => tempRating = rating),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          minimumSize: const Size(0, 46),
                        ),
                        onPressed: () {
                          tempSkill = 'all';
                          tempRating = 0.0;
                          Navigator.of(sheetContext).pop(true);
                        },
                        child: const Text('Reset'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(0, 46),
                          side: BorderSide.none,
                        ),
                        onPressed: () => Navigator.of(sheetContext).pop(true),
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    if (applied == true && mounted) {
      setState(() {
        _skillFilter = tempSkill;
        _minRating = tempRating;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentTab,
        children: [
          _buildExploreTab(textTheme),
          const BookingsScreen(),
          ProfileScreen(
            onCityChanged: (newCity) {
              setState(() => _city = newCity);
              _fetchWorkers();
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surfaceDim,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTab,
          onTap: (index) => setState(() => _currentTab = index),
          backgroundColor: AppColors.surfaceDim,
          selectedItemColor: AppColors.accent,
          unselectedItemColor: AppColors.textSecondary,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore_rounded),
              label: 'Explore',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined),
              activeIcon: Icon(Icons.calendar_month_rounded),
              label: 'Bookings',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExploreTab(TextTheme textTheme) {
    final allCategories = [
      'All',
      ..._categories.map((c) => c['name'].toString()),
    ];
    final visibleWorkers = _filteredWorkers;

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: _fetchWorkers,
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
            vertical: AppSpacing.md,
          ),
          children: [
            // Top bar: Location selector pill + Notifications + Profile
            Row(
              children: [
                InkWell(
                  onTap: _changeCityDialog,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md - 2,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.accent,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.xs + 2),
                        Text(_city, style: textTheme.labelLarge),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => setState(() => _currentTab = 1),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textPrimary,
                  ),
                  tooltip: 'Bookings & Quote Updates',
                ),
                const SizedBox(width: AppSpacing.xs),
                InkWell(
                  onTap: () => setState(() => _currentTab = 2),
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.6),
                      ),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Search bar + Filter button
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onSubmitted: (_) => _fetchWorkers(),
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    cursorColor: AppColors.accent,
                    decoration: InputDecoration(
                      fillColor: AppColors.surface,
                      hintText: 'Search plumber, electrician, AC repair...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                _fetchWorkers();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Material(
                  color: (_skillFilter != 'all' || _minRating > 0)
                      ? AppColors.accent
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  child: InkWell(
                    onTap: _openFilterSheet,
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.xl),
                        border: Border.all(
                          color: (_skillFilter != 'all' || _minRating > 0)
                              ? AppColors.accent
                              : AppColors.border,
                        ),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: (_skillFilter != 'all' || _minRating > 0)
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Horizontal category chips
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: allCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final cat = allCategories[index];
                  final isSelected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() => _selectedCategory = cat);
                      _fetchWorkers();
                    },
                    selectedColor: AppColors.accent,
                    backgroundColor: AppColors.surface,
                    labelStyle: textTheme.labelMedium?.copyWith(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      side: BorderSide(
                        color: isSelected ? AppColors.accent : AppColors.border,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // 100% Background Verified Pros trust banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.xl),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.28),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '100% Background Verified Pros',
                          style: textTheme.labelLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Inspected profiles & upfront price quotes before work starts',
                          style: textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // Section header with live count
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nearby Verified Experts',
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Transparent upfront quotes in $_city',
                        style: textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Showing ${visibleWorkers.length} pros',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.xl * 1.5),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              )
            else if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xl),
                child: Column(
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 40,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: 140,
                      child: ElevatedButton(
                        onPressed: _fetchWorkers,
                        child: const Text('Retry'),
                      ),
                    ),
                  ],
                ),
              )
            else if (visibleWorkers.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xl * 1.5),
                child: Center(
                  child: Text(
                    'No verified workers found for this filter in $_city.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                ),
              )
            else
              ...visibleWorkers.map((w) => _buildWorkerCard(textTheme, w)),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerCard(TextTheme textTheme, Map<String, dynamic> worker) {
    final user = (worker['user'] as Map<String, dynamic>?) ?? {};
    final fullName = (user['full_name'] ?? user['username'] ?? 'Worker')
        .toString();
    final skillRaw = (worker['skill_level'] ?? 'beginner').toString();
    final skillLevel = '${skillRaw[0].toUpperCase()}${skillRaw.substring(1)}';
    final isAvailable = worker['is_available'] == true;
    final completedJobs = worker['completed_jobs'] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primary,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.45),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        fullName.isNotEmpty ? fullName[0].toUpperCase() : 'W',
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isAvailable
                            ? AppColors.success
                            : AppColors.textMuted,
                        border: Border.all(
                          color: AppColors.surface,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            fullName,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(
                          Icons.verified_rounded,
                          color: AppColors.success,
                          size: 17,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${worker['category_name']} • ${worker['experience_years']} yrs exp',
                      style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$completedJobs jobs done • ${isAvailable ? 'Available' : 'Busy'}',
                      style: textTheme.labelSmall?.copyWith(
                        color: isAvailable
                            ? AppColors.success
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs + 1,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '★ ${worker['average_rating']} • $skillLevel',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                side: BorderSide.none,
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => WorkerProfileScreen(
                      workerId: (worker['id'] as num).toInt(),
                      initialWorker: worker,
                    ),
                  ),
                );
              },
              label: Text(
                'View & Book',
                style: textTheme.labelLarge?.copyWith(color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
