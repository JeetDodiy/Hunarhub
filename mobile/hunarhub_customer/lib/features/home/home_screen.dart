import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../bookings/bookings_screen.dart';
import '../profile/profile_screen.dart';
import '../requests/chat_quote_screen.dart';
import '../workers/worker_profile_screen.dart';

/// Screen 1: HunarHub Customer Home & main 3-tab shell
/// (`Home` | `Bookings` | `Profile`).
///
/// Renders strictly live API data from `/categories/`, `/workers/`, and
/// `/requests/` plus saved `SharedPreferences` profile info — no dummy data.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _dio = ApiClient.createDio();
  final _searchController = TextEditingController();

  int _currentTab = 0;
  String _userName = '';
  String _city = 'Rajkot';
  String _savedAddress = '';
  String _selectedCategory = 'All';
  String _skillFilter = 'all';
  double _minRating = 0.0;
  List<dynamic> _categories = [];
  List<Map<String, dynamic>> _workers = [];
  Map<String, dynamic>? _activeRequest;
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
    setState(() {
      _userName = (prefs.getString('user_name') ?? '').trim();
      _city = prefs.getString('user_city') ?? 'Rajkot';
      _savedAddress = _stripMapLine(prefs.getString('user_address') ?? '');
    });
    await Future.wait([
      _fetchCategories(),
      _fetchWorkers(),
      _fetchActiveRequest(),
    ]);
  }

  String _stripMapLine(String raw) {
    return raw
        .split('\n')
        .where((line) => !line.trimLeft().startsWith('Map:'))
        .join(', ')
        .trim();
  }

  String get _greetingText {
    if (_userName.isEmpty) return 'Namaste';
    final first = _userName.split(RegExp(r'\s+')).first;
    return first.isEmpty ? 'Namaste' : 'Namaste, $first';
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

  Future<void> _fetchActiveRequest() async {
    try {
      final res = await _dio.get('/requests/');
      if (!mounted) return;
      if (res.data is List) {
        Map<String, dynamic>? latestActive;
        for (final item in res.data as List) {
          if (item is Map<String, dynamic>) {
            final status = (item['status'] ?? '').toString();
            if (status != 'completed' && status != 'cancelled') {
              latestActive = item;
              break;
            }
          }
        }
        setState(() => _activeRequest = latestActive);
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

  Future<void> _refreshHome() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userName = (prefs.getString('user_name') ?? '').trim();
        _city = prefs.getString('user_city') ?? _city;
        _savedAddress = _stripMapLine(prefs.getString('user_address') ?? '');
      });
    }
    await Future.wait([
      _fetchCategories(),
      _fetchWorkers(),
      _fetchActiveRequest(),
    ]);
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

  IconData _categoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('plumb') || lower.contains('water') || lower.contains('pipe')) {
      return Icons.plumbing_rounded;
    }
    if (lower.contains('electr') || lower.contains('wire')) {
      return Icons.bolt_rounded;
    }
    if (lower.contains('carpent') || lower.contains('wood') || lower.contains('furn')) {
      return Icons.handyman_rounded;
    }
    if (lower.contains('ac') || lower.contains('cool') || lower.contains('appl')) {
      return Icons.ac_unit_rounded;
    }
    if (lower.contains('clean') || lower.contains('maid')) {
      return Icons.cleaning_services_rounded;
    }
    if (lower.contains('paint')) {
      return Icons.format_paint_rounded;
    }
    if (lower.contains('all')) {
      return Icons.grid_view_rounded;
    }
    return Icons.build_rounded;
  }

  Future<void> _changeCityDialog() async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _ChangeCityDialog(initialCity: _city),
    );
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
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final hunarColors = context.hunarColors;
          final textTheme = theme.textTheme;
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
                  runSpacing: AppSpacing.sm,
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
                          backgroundColor: hunarColors.surfaceContainer,
                          labelStyle: textTheme.labelSmall?.copyWith(
                            color: selected
                                ? AppColors.primary
                                : colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.full),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.accent
                                  : hunarColors.border,
                            ),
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
                  runSpacing: AppSpacing.sm,
                  children: [0.0, 3.5, 4.0, 4.5].map((rating) {
                    final selected = tempRating == rating;
                    final label = rating == 0.0 ? 'Any' : '$rating+ ★';
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: AppColors.accent,
                      backgroundColor: hunarColors.surfaceContainer,
                      labelStyle: textTheme.labelSmall?.copyWith(
                        color: selected
                            ? AppColors.primary
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        side: BorderSide(
                          color: selected
                              ? AppColors.accent
                              : hunarColors.border,
                        ),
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
                          foregroundColor: colorScheme.onSurface,
                          side: BorderSide(color: hunarColors.border),
                          minimumSize: const Size(0, 48),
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
                          minimumSize: const Size(0, 48),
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(
        index: _currentTab,
        children: [
          _buildHomeTab(context, textTheme),
          const BookingsScreen(),
          ProfileScreen(
            onCityChanged: (newCity) {
              setState(() => _city = newCity);
              _refreshHome();
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(top: BorderSide(color: hunarColors.borderSubtle)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTab,
          onTap: (index) {
            setState(() => _currentTab = index);
            if (index == 0) {
              _fetchActiveRequest();
            }
          },
          backgroundColor: colorScheme.surface,
          selectedItemColor: theme.brightness == Brightness.dark
              ? AppColors.accent
              : AppColors.primary,
          unselectedItemColor: hunarColors.textMuted,
          selectedLabelStyle: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: textTheme.labelSmall,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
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

  Widget _buildHomeTab(BuildContext context, TextTheme textTheme) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final visibleWorkers = _filteredWorkers;
    final hasActiveFilters = _skillFilter != 'all' || _minRating > 0;
    final activeReq = _activeRequest;
    final allCategories = [
      'All',
      ..._categories.map((c) => c['name'].toString()),
    ];

    return Column(
      children: [
        // Top docked header bar matching reference mockup
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(bottom: BorderSide(color: hunarColors.borderSubtle)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 4,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                      border: Border.all(
                        color: isDark ? AppColors.accent : AppColors.secondary,
                        width: 1.5,
                      ),
                    ),
                    child: ClipOval(
                      child: Transform.scale(
                        scale: 1.32,
                        child: Image.asset(
                          'assets/midea/customer_logo.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Expanded(
                    child: InkWell(
                      onTap: _changeCityDialog,
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Customer Home',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: hunarColors.goldText,
                              ),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(
                                  _city,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: hunarColors.textMuted,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 15,
                                color: hunarColors.textMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const ThemeModeToggleButton(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _currentTab = 1),
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      color: colorScheme.onSurface,
                    ),
                    tooltip: 'Bookings & Quote Updates',
                  ),
                  const SizedBox(width: 2),
                  InkWell(
                    onTap: () => setState(() => _currentTab = 2),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? AppColors.accent : AppColors.primary,
                      ),
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: 20,
                        color: isDark ? AppColors.primary : AppColors.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Scrollable home body
        Expanded(
          child: RefreshIndicator(
            color: hunarColors.goldText,
            backgroundColor: colorScheme.surface,
            onRefresh: _refreshHome,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md + 4,
                AppSpacing.md + 2,
                AppSpacing.md + 4,
                AppSpacing.lg,
              ),
              children: [
                // Greeting + 100% Verified badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greetingText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                size: 15,
                                color: hunarColors.goldText,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _savedAddress.isNotEmpty
                                      ? _savedAddress
                                      : _city,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: AppSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: hunarColors.accentSoft,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        border: Border.all(
                          color: hunarColors.goldText.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 13,
                            color: hunarColors.goldText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '100% Verified',
                            maxLines: 1,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: hunarColors.goldText,
                            ),
                          ),
                        ],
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
                        onChanged: (_) => setState(() {}),
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        cursorColor: hunarColors.goldText,
                        decoration: InputDecoration(
                          fillColor: colorScheme.surface,
                          hintText: 'Search plumber, electrician, AC repair...',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: hunarColors.textMuted,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: hunarColors.textMuted,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                    _fetchWorkers();
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Material(
                      color: hasActiveFilters
                          ? AppColors.accent
                          : colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: _openFilterSheet,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: hasActiveFilters
                                  ? AppColors.accent
                                  : hunarColors.border,
                            ),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: hasActiveFilters
                                ? AppColors.primary
                                : colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // Quick Services grid (rendered from real /categories/)
                if (_categories.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Quick Services',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Tap to filter',
                        style: textTheme.labelSmall?.copyWith(
                          color: hunarColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  SizedBox(
                    height: 98,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: allCategories.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppSpacing.sm + 2),
                      itemBuilder: (context, index) {
                        final cat = allCategories[index];
                        final isSelected = cat == _selectedCategory;
                        return _buildQuickServiceTile(
                          context,
                          textTheme,
                          label: cat,
                          icon: _categoryIcon(cat),
                          selected: isSelected,
                          onTap: () {
                            setState(() => _selectedCategory = cat);
                            _fetchWorkers();
                          },
                        );
                      },
                    ),
                  ),
                ],
                // Active Request Card (shown ONLY when a real active request exists)
                if (activeReq != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _buildActiveRequestCard(context, textTheme, activeReq),
                ],
                const SizedBox(height: AppSpacing.lg),
                // Nearby Verified Experts section header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Nearby Verified Experts',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: hunarColors.accentSoft,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        border: Border.all(
                          color: hunarColors.goldText.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '${visibleWorkers.length} pros',
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: hunarColors.goldText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (_isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl * 1.5,
                    ),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: hunarColors.goldText,
                      ),
                    ),
                  )
                else if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: hunarColors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 38,
                          color: hunarColors.textMuted,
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
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _refreshHome,
                            child: const Text('Retry'),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (visibleWorkers.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: hunarColors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.person_search_outlined,
                          size: 38,
                          color: hunarColors.textMuted,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'No verified experts found for this filter in $_city.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  )
                else
                  ...visibleWorkers.map(
                    (w) => _buildWorkerCard(context, textTheme, w),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickServiceTile(
    BuildContext context,
    TextTheme textTheme, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.fastCurve,
        width: 84,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs + 2,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? (isDark ? AppColors.accent : AppColors.secondary)
                : hunarColors.borderSubtle,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? hunarColors.accentSoft
                    : hunarColors.surfaceContainer,
              ),
              child: Icon(
                icon,
                size: 21,
                color: selected ? hunarColors.goldText : colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? hunarColors.goldText : colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveRequestCard(
    BuildContext context,
    TextTheme textTheme,
    Map<String, dynamic> req,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;
    final status = (req['status'] ?? 'pending').toString();
    final workerName = (req['worker_name'] ?? 'Worker').toString();
    final categoryName = (req['category_name'] ?? 'Service').toString();
    final description = (req['problem_description'] ?? '').toString();
    final quote = req['quote'] as Map<String, dynamic>?;

    final statusLabel = switch (status) {
      'quoted' => 'Active • Quote Received',
      'accepted' => 'Active • In Progress',
      _ => 'Active • Pending Quote',
    };
    final statusColor = status == 'accepted'
        ? hunarColors.success
        : hunarColors.goldText;

    return InkWell(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ChatQuoteScreen(request: req)),
        );
        _fetchActiveRequest();
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: hunarColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadii.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  quote != null
                      ? '₹${quote['estimated_cost']} est.'
                      : 'Awaiting quote',
                  maxLines: 1,
                  style: textTheme.labelLarge?.copyWith(
                    color: quote != null
                        ? colorScheme.onSurface
                        : hunarColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    workerName.isNotEmpty ? workerName[0].toUpperCase() : 'W',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$workerName • $categoryName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? AppColors.accent : AppColors.primary,
                  ),
                  child: Icon(
                    Icons.near_me_outlined,
                    size: 19,
                    color: isDark ? AppColors.primary : AppColors.onPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerCard(
    BuildContext context,
    TextTheme textTheme,
    Map<String, dynamic> worker,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;
    final user = (worker['user'] as Map<String, dynamic>?) ?? {};
    final fullName = (user['full_name'] ?? user['username'] ?? 'Worker')
        .toString();
    final categoryName = (worker['category_name'] ?? 'Service Pro').toString();
    final expYears = worker['experience_years'] ?? 0;
    final skillRaw = (worker['skill_level'] ?? 'beginner').toString();
    final skillLevel = '${skillRaw[0].toUpperCase()}${skillRaw.substring(1)}';
    final isAvailable = worker['is_available'] == true;
    final isVerified = worker['is_verified'] == true;
    final completedJobs = worker['completed_jobs'] ?? 0;
    final rating = worker['average_rating'] ?? '0.0';

    void openProfile() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WorkerProfileScreen(
            workerId: (worker['id'] as num).toInt(),
            initialWorker: worker,
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: hunarColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.55),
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
              const SizedBox(width: AppSpacing.sm + 4),
              // Info + Skill pill + Rating
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Text(
                                fullName,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (isVerified)
                                Icon(
                                  Icons.verified_rounded,
                                  color: hunarColors.success,
                                  size: 16,
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: hunarColors.accentSoft,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.full,
                                  ),
                                ),
                                child: Text(
                                  skillLevel,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: hunarColors.goldText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isAvailable
                                ? hunarColors.success.withValues(alpha: 0.14)
                                : hunarColors.accentSoft,
                            borderRadius: BorderRadius.circular(AppRadii.full),
                          ),
                          child: Text(
                            isAvailable ? 'Available' : 'Busy',
                            maxLines: 1,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: isAvailable
                                  ? hunarColors.success
                                  : hunarColors.goldText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$categoryName • $expYears yrs exp',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: hunarColors.goldText,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            '$rating ($completedJobs jobs done)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md - 2),
          // Bottom action strip matching mockup (strictly real data / quote mode)
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md - 2,
              AppSpacing.sm + 2,
              AppSpacing.sm + 2,
              AppSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: hunarColors.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pricing',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: hunarColors.textMuted,
                        ),
                      ),
                      Text(
                        'Upfront Quote',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isAvailable
                          ? (isDark ? AppColors.accent : AppColors.primary)
                          : (isDark
                                ? colorScheme.surface
                                : hunarColors.borderSubtle),
                      foregroundColor: isAvailable
                          ? (isDark ? AppColors.primary : AppColors.onPrimary)
                          : colorScheme.onSurface,
                      minimumSize: const Size(112, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: openProfile,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        isAvailable ? 'Book Now' : 'Schedule',
                        maxLines: 1,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isAvailable
                              ? (isDark
                                    ? AppColors.primary
                                    : AppColors.onPrimary)
                              : colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeCityDialog extends StatefulWidget {
  final String initialCity;

  const _ChangeCityDialog({required this.initialCity});

  @override
  State<_ChangeCityDialog> createState() => _ChangeCityDialogState();
}

class _ChangeCityDialogState extends State<_ChangeCityDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialCity);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(_controller.text.trim());
  }

  void _cancel() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;

    return AlertDialog(
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: hunarColors.border),
      ),
      title: const Text('Change City'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        cursorColor: hunarColors.goldText,
        decoration: const InputDecoration(
          hintText: 'Enter your city (e.g. Rajkot)',
        ),
      ),
      actions: [
        TextButton(onPressed: _cancel, child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.primary,
            minimumSize: const Size(88, 40),
          ),
          onPressed: _submit,
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
