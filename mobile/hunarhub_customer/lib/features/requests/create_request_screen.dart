import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../login/signup_card.dart';
import 'chat_quote_screen.dart';
import 'map_address_picker_screen.dart';

/// Screen 3: Describe Your Problem, attach a photo, pick/auto-fill/edit
/// service address on a live map, choose preferred time, and submit
/// `POST /requests/` to launch [ChatQuoteScreen].
class CreateRequestScreen extends StatefulWidget {
  final Map<String, dynamic> worker;

  const CreateRequestScreen({super.key, required this.worker});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _dio = ApiClient.createDio();
  final _formKey = GlobalKey<FormState>();
  final _problemController = TextEditingController();
  final _addressController = TextEditingController();
  final _picker = ImagePicker();

  static const List<String> _timeSlots = [
    'As Soon As Possible',
    'Today Evening',
    'Tomorrow Morning',
  ];

  String _selectedTime = _timeSlots.first;
  String _city = '';
  double? _lat;
  double? _lng;
  bool _includeMapLink = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  Uint8List? _photoBytes;
  String? _photoName;

  @override
  void initState() {
    super.initState();
    _loadSavedAddress();
  }

  @override
  void dispose() {
    _problemController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedAddress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _city = prefs.getString('user_city') ?? '';
      _addressController.text = prefs.getString('user_address') ?? '';
      _lat = prefs.getDouble('user_lat');
      _lng = prefs.getDouble('user_lng');
    });
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoName = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open image picker.')),
      );
    }
  }

  Future<void> _openMapPicker() async {
    final result = await Navigator.of(context).push<PickedAddressResult>(
      MaterialPageRoute(
        builder: (_) => MapAddressPickerScreen(
          initialAddress: _addressController.text.trim(),
          initialCity: _city,
          initialLat: _lat,
          initialLng: _lng,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _addressController.text = result.formattedAddress;
      _city = result.city;
      _lat = result.latitude;
      _lng = result.longitude;
      _includeMapLink = result.includeMapLink;
    });
  }

  Future<void> _submitRequest() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final rawAddress = _addressController.text.trim();
    final fullAddress = (_includeMapLink && _lat != null && _lng != null)
        ? '$rawAddress\nMap: https://www.google.com/maps?q=${_lat!.toStringAsFixed(6)},${_lng!.toStringAsFixed(6)}'
        : rawAddress;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_address', rawAddress);
      if (_city.isNotEmpty) {
        await prefs.setString('user_city', _city);
      }

      final formData = FormData.fromMap({
        'worker': widget.worker['id'],
        'problem_description': _problemController.text.trim(),
        'service_address': fullAddress,
        'preferred_time': _selectedTime,
        if (_photoBytes != null && _photoName != null)
          'problem_image': MultipartFile.fromBytes(
            _photoBytes!,
            filename: _photoName!,
          ),
      });

      final res = await _dio.post('/requests/', data: formData);
      if (!mounted) return;
      final created = res.data as Map<String, dynamic>;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ChatQuoteScreen(
            request: created,
            worker: widget.worker,
          ),
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = extractAuthError(e));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not submit request. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;
    final user = (widget.worker['user'] as Map<String, dynamic>?) ?? {};
    final workerName = (user['full_name'] ?? user['username'] ?? 'Worker')
        .toString();
    final categoryName = (widget.worker['category_name'] ?? 'Service Pro')
        .toString();
    final isVerified = widget.worker['is_verified'] == true;
    final isAvailable = widget.worker['is_available'] == true;
    final skill = (widget.worker['skill_level'] ?? 'beginner').toString();
    final skillLabel = '${skill[0].toUpperCase()}${skill.substring(1)}';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Describe Your Problem', style: textTheme.titleLarge),
        actions: const [ThemeModeToggleButton(), SizedBox(width: AppSpacing.xs)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
            vertical: AppSpacing.md,
          ),
          children: [
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm + 4),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: hunarColors.error.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hunarColors.error.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  _errorMessage!,
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
            // Worker booking header card
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: hunarColors.border),
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          workerName.isNotEmpty
                              ? workerName[0].toUpperCase()
                              : 'W',
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isAvailable
                                ? hunarColors.success
                                : hunarColors.textMuted,
                            border: Border.all(
                              color: colorScheme.surface,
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
                                'Booking: $workerName',
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium,
                              ),
                            ),
                            if (isVerified) ...[
                              const SizedBox(width: AppSpacing.xs),
                              Icon(
                                Icons.verified_rounded,
                                size: 17,
                                color: hunarColors.success,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$skillLabel $categoryName • ${widget.worker['experience_years'] ?? 0} yrs exp',
                          style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Issue Details', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _problemController,
              maxLines: 4,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
              cursorColor: hunarColors.goldText,
              validator: (val) {
                if (val == null || val.trim().length < 5) {
                  return 'Please describe your problem clearly (min 5 chars).';
                }
                return null;
              },
              decoration: const InputDecoration(
                hintText:
                    'Example: Kitchen sink pipe is leaking continuously under the cabinet.',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Problem Photo', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            InkWell(
              onTap: _pickPhoto,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: hunarColors.accentSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: hunarColors.goldText.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.camera_alt_outlined,
                        color: hunarColors.goldText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _photoBytes == null
                                ? 'Upload Problem Photo'
                                : 'Change Problem Photo',
                            style: textTheme.labelLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _photoBytes == null
                                ? 'Optional • Helps worker quote accurately'
                                : '1 photo attached ($_photoName)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: hunarColors.goldText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_photoBytes != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              _photoBytes!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: -6,
                            right: -6,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _photoBytes = null;
                                  _photoName = null;
                                });
                              },
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 13,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Service Address',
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
                  onPressed: _openMapPicker,
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('Pick on Map'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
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
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                    cursorColor: hunarColors.goldText,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter or pick your service address.';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: 'Flat / House No., Street, Landmark, City',
                      prefixIcon: Icon(
                        Icons.location_on_outlined,
                        color: hunarColors.goldText,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.pin_drop_outlined,
                        size: 14,
                        color: hunarColors.textMuted,
                      ),
                      const SizedBox(width: AppSpacing.xs + 2),
                      Expanded(
                        child: Text(
                          (_lat != null && _lng != null)
                              ? 'Map pin attached (${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)})'
                              : 'Tap "Pick on Map" to auto-fill & pin exact place',
                          style: textTheme.labelSmall?.copyWith(
                            color: (_lat != null && _lng != null)
                                ? hunarColors.success
                                : hunarColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Preferred Time', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: _timeSlots.map((slot) {
                final selected = slot == _selectedTime;
                return ChoiceChip(
                  label: Text(slot),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _selectedTime = slot),
                  selectedColor: AppColors.accent,
                  backgroundColor: hunarColors.surfaceContainer,
                  labelStyle: textTheme.labelMedium?.copyWith(
                    color: selected ? AppColors.primary : colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    side: BorderSide(
                      color: selected ? AppColors.accent : hunarColors.border,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.md - 2,
          AppSpacing.screenMargin,
          AppSpacing.md + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(top: BorderSide(color: hunarColors.border)),
        ),
        child: SizedBox(
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _isSubmitting ? null : _submitRequest,
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Send Request & Start Chat',
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const Icon(
                          Icons.send_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
