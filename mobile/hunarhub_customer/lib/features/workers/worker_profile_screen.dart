import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../requests/create_request_screen.dart';

/// Screen 2: Worker Profile fetched live from `GET /workers/<id>/`.
/// Styled strictly with `design_system.md` tokens (`AppColors`, `AppSpacing`,
/// `AppRadii`, `AppMotion`).
class WorkerProfileScreen extends StatefulWidget {
  final int workerId;
  final Map<String, dynamic>? initialWorker;

  const WorkerProfileScreen({
    super.key,
    required this.workerId,
    this.initialWorker,
  });

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  final _dio = ApiClient.createDio();

  Map<String, dynamic>? _worker;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _worker = widget.initialWorker;
    _fetchWorkerDetail();
  }

  Future<void> _fetchWorkerDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await _dio.get('/workers/${widget.workerId}/');
      if (!mounted) return;
      if (res.data is Map<String, dynamic>) {
        setState(() => _worker = res.data as Map<String, dynamic>);
      }
    } on DioException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load worker profile. Pull down to retry.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unexpected error loading worker details.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _shareProfile() async {
    final w = _worker;
    if (w == null) return;
    final user = (w['user'] as Map<String, dynamic>?) ?? {};
    final summary =
        '${user['full_name'] ?? 'Worker'} — ${w['category_name'] ?? 'Service Pro'} (${user['city'] ?? ''}) • ${w['average_rating'] ?? '0.0'}★ • ${w['experience_years'] ?? 0} yrs exp on HunarHub';
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Worker profile copied to clipboard')),
    );
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final worker = _worker;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDim,
        shape: const Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
        title: Text('Worker Profile', style: textTheme.titleLarge),
        actions: [
          IconButton(
            onPressed: worker == null ? null : _shareProfile,
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share Profile',
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: _buildBody(textTheme, worker),
      bottomNavigationBar: worker == null ? null : _buildBottomBar(textTheme, worker),
    );
  }

  Widget _buildBody(TextTheme textTheme, Map<String, dynamic>? worker) {
    if (_isLoading && worker == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    if (worker == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.person_off_outlined,
                size: 42,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _errorMessage ?? 'Worker profile not found.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: 160,
                child: ElevatedButton(
                  onPressed: _fetchWorkerDetail,
                  child: const Text('Retry'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final user = (worker['user'] as Map<String, dynamic>?) ?? {};
    final fullName = (user['full_name'] ?? user['username'] ?? 'Worker')
        .toString();
    final city = (user['city'] ?? '').toString();
    final categoryName = (worker['category_name'] ?? 'Service Pro').toString();
    final skillRaw = (worker['skill_level'] ?? 'beginner').toString();
    final skillLabel =
        '${skillRaw[0].toUpperCase()}${skillRaw.substring(1)} Level';
    final experienceYears = worker['experience_years'] ?? 0;
    final completedJobs = worker['completed_jobs'] ?? 0;
    final rating = worker['average_rating'] ?? '0.0';
    final isVerified = worker['is_verified'] == true;
    final isAvailable = worker['is_available'] == true;
    final bio = (worker['bio'] ?? '').toString().trim();
    final reviews = (worker['reviews'] is List)
        ? (worker['reviews'] as List).cast<Map<String, dynamic>>()
        : <Map<String, dynamic>>[];

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: _fetchWorkerDetail,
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
                color: AppColors.error.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _errorMessage!,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          // Hero identity card
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.6),
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        fullName.isNotEmpty ? fullName[0].toUpperCase() : 'W',
                        style: textTheme.displayMedium?.copyWith(
                          color: AppColors.accent,
                          fontSize: 34,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isAvailable
                              ? AppColors.success
                              : AppColors.textMuted,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        fullName,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineSmall,
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: AppSpacing.xs + 2),
                      const Icon(
                        Icons.verified_rounded,
                        color: AppColors.success,
                        size: 20,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  city.isEmpty ? categoryName : '$categoryName • $city',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md - 2,
                    vertical: AppSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        size: 14,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: AppSpacing.xs + 2),
                      Text(
                        skillLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.sm + 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDim,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStatCell(
                          textTheme,
                          value: '$rating ★',
                          label: 'Rating',
                          accentValue: true,
                        ),
                      ),
                      Container(width: 1, height: 32, color: AppColors.border),
                      Expanded(
                        child: _buildStatCell(
                          textTheme,
                          value: '$completedJobs',
                          label: 'Jobs Done',
                        ),
                      ),
                      Container(width: 1, height: 32, color: AppColors.border),
                      Expanded(
                        child: _buildStatCell(
                          textTheme,
                          value: '$experienceYears Yrs',
                          label: 'Experience',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // About & Skills card
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About & Skills', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  bio.isEmpty
                      ? 'Verified $categoryName serving $city with upfront price quotes before starting any job.'
                      : bio,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _buildSkillChip(textTheme, categoryName),
                    _buildSkillChip(textTheme, skillLabel),
                    _buildSkillChip(
                      textTheme,
                      isAvailable ? 'Available Now' : 'Currently Busy',
                      dotColor: isAvailable
                          ? AppColors.success
                          : AppColors.textMuted,
                    ),
                    if (isVerified)
                      _buildSkillChip(
                        textTheme,
                        'ID Verified',
                        dotColor: AppColors.success,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Customer Reviews section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Customer Reviews', style: textTheme.titleLarge),
              Text(
                '$rating (${reviews.length})',
                style: textTheme.labelMedium?.copyWith(color: AppColors.accent),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            )
          else if (reviews.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.xl),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.rate_review_outlined,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Text(
                      'No customer reviews yet. Be the first to review after your service.',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )
          else
            ...reviews.map((review) => _buildReviewCard(textTheme, review)),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }

  Widget _buildStatCell(
    TextTheme textTheme, {
    required String value,
    required String label,
    bool accentValue = false,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            color: accentValue ? AppColors.accent : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs - 1),
        Text(label, style: textTheme.labelSmall),
      ],
    );
  }

  Widget _buildSkillChip(
    TextTheme textTheme,
    String label, {
    Color dotColor = AppColors.accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 4,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceDim,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(TextTheme textTheme, Map<String, dynamic> review) {
    final customerName = (review['customer_name'] ?? 'Customer').toString();
    final rating = (review['rating'] as num?)?.toInt() ?? 0;
    final comment = (review['comment'] ?? '').toString().trim();
    final date = _formatDate(review['created_at']?.toString());
    final initials = customerName.length >= 2
        ? customerName.substring(0, 2).toUpperCase()
        : customerName.isNotEmpty
        ? customerName[0].toUpperCase()
        : 'C';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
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
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.surfaceContainer,
                child: Text(
                  initials,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textPrimary,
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
                      customerName,
                      style: textTheme.labelLarge,
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (index) => Icon(
                          index < rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 14,
                          color: index < rating
                              ? AppColors.accent
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (date.isNotEmpty) Text(date, style: textTheme.labelSmall),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(comment, style: textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomBar(TextTheme textTheme, Map<String, dynamic> worker) {
    final isAvailable = worker['is_available'] == true;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.md - 2,
        AppSpacing.screenMargin,
        AppSpacing.md + bottomInset,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceDim,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status', style: textTheme.labelSmall),
                Text(
                  isAvailable ? 'Available' : 'Busy',
                  style: textTheme.titleMedium?.copyWith(
                    color: isAvailable
                        ? AppColors.success
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.primary,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CreateRequestScreen(worker: worker),
                    ),
                  );
                },
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(
                  'Request Service',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
