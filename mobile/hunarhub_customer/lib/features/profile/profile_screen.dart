import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../auth/splash_screen.dart';
import '../requests/map_address_picker_screen.dart';

/// Screen 6: Customer Profile showing real saved account data, live booking
/// counts, editable saved address/city (with Map Picker shortcut), and Logout.
class ProfileScreen extends StatefulWidget {
  final ValueChanged<String>? onCityChanged;

  const ProfileScreen({super.key, this.onCityChanged});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _dio = ApiClient.createDio();

  String _name = 'Customer';
  String _username = '';
  String _phone = '';
  String _email = '';
  String _city = 'Rajkot';
  String _address = '';
  double? _lat;
  double? _lng;
  int _activeCount = 0;
  int _completedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _fetchBookingStats();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _name = prefs.getString('user_name') ?? 'Customer';
      _username = prefs.getString('user_username') ?? '';
      _phone = prefs.getString('user_phone') ?? '';
      _email = prefs.getString('user_email') ?? '';
      _city = prefs.getString('user_city') ?? 'Rajkot';
      _address = prefs.getString('user_address') ?? '';
      _lat = prefs.getDouble('user_lat');
      _lng = prefs.getDouble('user_lng');
    });
  }

  Future<void> _fetchBookingStats() async {
    try {
      final res = await _dio.get('/requests/');
      if (!mounted) return;
      if (res.data is List) {
        int active = 0;
        int completed = 0;
        for (final item in res.data as List) {
          if (item is Map<String, dynamic>) {
            final status = (item['status'] ?? '').toString();
            if (status == 'completed') {
              completed++;
            } else if (status != 'cancelled') {
              active++;
            }
          }
        }
        setState(() {
          _activeCount = active;
          _completedCount = completed;
        });
      }
    } catch (_) {}
  }

  Future<void> _editAddressOnMap() async {
    final result = await Navigator.of(context).push<PickedAddressResult>(
      MaterialPageRoute(
        builder: (_) => MapAddressPickerScreen(
          initialAddress: _address,
          initialCity: _city,
          initialLat: _lat,
          initialLng: _lng,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _address = result.formattedAddress;
      _city = result.city;
      _lat = result.latitude;
      _lng = result.longitude;
    });
    widget.onCityChanged?.call(result.city);
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString('theme_mode');
    await prefs.clear();
    if (savedTheme != null) {
      await prefs.setString('theme_mode', savedTheme);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SplashScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('My Profile', style: textTheme.headlineSmall),
        actions: const [ThemeModeToggleButton(), SizedBox(width: AppSpacing.xs)],
      ),
      body: RefreshIndicator(
        color: hunarColors.goldText,
        backgroundColor: colorScheme.surface,
        onRefresh: () async {
          await _loadProfile();
          await _fetchBookingStats();
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
            vertical: AppSpacing.lg,
          ),
          children: [
            // Identity header card
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: hunarColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                      border: Border.all(
                        color: hunarColors.goldText.withValues(alpha: 0.7),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _name.isNotEmpty ? _name[0].toUpperCase() : 'C',
                      style: textTheme.headlineLarge?.copyWith(
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(_name, style: textTheme.headlineSmall),
                  if (_username.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '@$_username',
                      style: textTheme.labelMedium?.copyWith(
                        color: hunarColors.goldText,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm + 4,
                    ),
                    decoration: BoxDecoration(
                      color: hunarColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: hunarColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _statCell(
                            context,
                            textTheme,
                            value: '$_activeCount',
                            label: 'Active Jobs',
                            accent: true,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: hunarColors.border,
                        ),
                        Expanded(
                          child: _statCell(
                            context,
                            textTheme,
                            value: '$_completedCount',
                            label: 'Completed',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Contact info card
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: hunarColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Details', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  _infoTile(
                    context,
                    textTheme,
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: _phone.isEmpty ? 'Not added' : _phone,
                  ),
                  Divider(height: AppSpacing.md, color: hunarColors.border),
                  _infoTile(
                    context,
                    textTheme,
                    icon: Icons.mail_outline_rounded,
                    label: 'Email',
                    value: _email.isEmpty ? 'Not added' : _email,
                  ),
                  Divider(height: AppSpacing.md, color: hunarColors.border),
                  _infoTile(
                    context,
                    textTheme,
                    icon: Icons.location_city_outlined,
                    label: 'City',
                    value: _city,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Saved service address card with Map Picker shortcut
            Container(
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Saved Service Address',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs + 2,
                            vertical: AppSpacing.xs,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _editAddressOnMap,
                        icon: const Icon(
                          Icons.edit_location_alt_outlined,
                          size: 16,
                        ),
                        label: const Text('Edit on Map'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _address.isEmpty
                        ? 'No default address saved yet. Pick your home location on the map to auto-fill bookings.'
                        : _address,
                    style: textTheme.bodyMedium,
                  ),
                  if (_lat != null && _lng != null) ...[
                    const SizedBox(height: AppSpacing.xs + 2),
                    Text(
                      'Pinned: ${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)}',
                      style: textTheme.labelSmall?.copyWith(
                        color: hunarColors.success,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Logout button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: hunarColors.error,
                  side: BorderSide(
                    color: hunarColors.error.withValues(alpha: 0.6),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(
                  'Log Out',
                  style: textTheme.labelLarge?.copyWith(
                    color: hunarColors.error,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCell(
    BuildContext context,
    TextTheme textTheme, {
    required String value,
    required String label,
    bool accent = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;

    return Column(
      children: [
        Text(
          value,
          style: textTheme.headlineSmall?.copyWith(
            color: accent ? hunarColors.goldText : colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(label, style: textTheme.labelSmall),
      ],
    );
  }

  Widget _infoTile(
    BuildContext context,
    TextTheme textTheme, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;

    return Row(
      children: [
        Icon(icon, size: 19, color: hunarColors.goldText),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.labelSmall),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
