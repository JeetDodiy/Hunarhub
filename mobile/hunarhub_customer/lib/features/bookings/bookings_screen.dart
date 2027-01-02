import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../login/signup_card.dart';
import '../requests/chat_quote_screen.dart';

/// Screen 5: My Bookings & Process Tracker (`Active` | `Completed`) plus
/// interactive Rate Your Experience bottom sheet wired to `POST /requests/<id>/review/`.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _dio = ApiClient.createDio();

  bool _showCompleted = false;
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _requests = [];

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await _dio.get('/requests/');
      if (!mounted) return;
      if (res.data is List) {
        setState(() {
          _requests = (res.data as List)
              .whereType<Map<String, dynamic>>()
              .toList();
        });
      }
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = extractAuthError(e));
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not load bookings.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markCompleted(int requestId) async {
    try {
      await _dio.patch('/requests/$requestId/complete/');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking marked as completed!')),
      );
      await _fetchRequests();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(extractAuthError(e))));
    }
  }

  Future<void> _openReviewSheet(Map<String, dynamic> request) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReviewBottomSheet(request: request),
    );
    if (submitted == true) {
      await _fetchRequests();
    }
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return '';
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
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;
    final filtered = _requests.where((r) {
      final status = (r['status'] ?? '').toString();
      final isDone = status == 'completed' || status == 'cancelled';
      return _showCompleted ? isDone : !isDone;
    }).toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('My Bookings', style: textTheme.headlineSmall),
        actions: [
          const ThemeModeToggleButton(),
          IconButton(
            onPressed: _fetchRequests,
            icon: Icon(Icons.refresh_rounded, color: hunarColors.textMuted),
            tooltip: 'Refresh bookings',
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenMargin,
              AppSpacing.md,
              AppSpacing.screenMargin,
              AppSpacing.sm,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: hunarColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _segmentTab(
                      context,
                      textTheme,
                      label: 'Active',
                      selected: !_showCompleted,
                      onTap: () => setState(() => _showCompleted = false),
                    ),
                  ),
                  Expanded(
                    child: _segmentTab(
                      context,
                      textTheme,
                      label: 'Completed',
                      selected: _showCompleted,
                      onTap: () => setState(() => _showCompleted = true),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: hunarColors.goldText,
              backgroundColor: colorScheme.surface,
              onRefresh: _fetchRequests,
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: hunarColors.goldText,
                      ),
                    )
                  : _errorMessage != null
                  ? ListView(
                      padding: const EdgeInsets.all(AppSpacing.screenMargin),
                      children: [
                        const SizedBox(height: AppSpacing.xl),
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 40,
                          color: hunarColors.textMuted,
                        ),
                        const SizedBox(height: AppSpacing.sm + 4),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: SizedBox(
                            width: 140,
                            child: ElevatedButton(
                              onPressed: _fetchRequests,
                              child: const Text('Retry'),
                            ),
                          ),
                        ),
                      ],
                    )
                  : filtered.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(AppSpacing.screenMargin),
                      children: [
                        const SizedBox(height: AppSpacing.xl * 1.5),
                        Icon(
                          _showCompleted
                              ? Icons.task_alt_rounded
                              : Icons.calendar_today_outlined,
                          size: 44,
                          color: hunarColors.textMuted,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          _showCompleted
                              ? 'No completed bookings yet.'
                              : 'No active service requests right now.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenMargin,
                        vertical: AppSpacing.sm,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) =>
                          _buildBookingCard(context, textTheme, filtered[index]),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentTab(
    BuildContext context,
    TextTheme textTheme, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hunarColors = context.hunarColors;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.fastCurve,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? AppColors.primary : AppColors.primary)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected
              ? Border.all(
                  color: isDark
                      ? AppColors.accent.withValues(alpha: 0.45)
                      : AppColors.primary,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: textTheme.labelLarge?.copyWith(
            color: selected
                ? (isDark ? AppColors.accent : AppColors.onPrimary)
                : hunarColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildBookingCard(
    BuildContext context,
    TextTheme textTheme,
    Map<String, dynamic> req,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;
    final requestId = (req['id'] as num).toInt();
    final workerName = (req['worker_name'] ?? 'Worker').toString();
    final categoryName = (req['category_name'] ?? 'Service').toString();
    final status = (req['status'] ?? 'pending').toString();
    final description = (req['problem_description'] ?? '').toString();
    final createdAt = _formatDate(req['created_at']?.toString());
    final quote = req['quote'] as Map<String, dynamic>?;
    final review = req['review'] as Map<String, dynamic>?;

    final (statusLabel, statusColor, stepIndex) = switch (status) {
      'quoted' => ('Quoted', hunarColors.goldText, 1),
      'accepted' => ('Accepted', hunarColors.success, 2),
      'completed' => ('Completed', hunarColors.success, 3),
      'cancelled' => ('Cancelled', hunarColors.error, 0),
      _ => ('Pending', hunarColors.textMuted, 0),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: hunarColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ChatQuoteScreen(request: req)),
          );
          _fetchRequests();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    workerName.isNotEmpty ? workerName[0].toUpperCase() : 'W',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$categoryName — $workerName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '#HH-$requestId${createdAt.isNotEmpty ? ' • $createdAt' : ''}',
                        style: textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(fontSize: 13),
            ),
            if (status != 'cancelled') ...[
              const SizedBox(height: AppSpacing.md - 2),
              _buildProgressSteps(context, textTheme, stepIndex),
            ],
            Divider(height: AppSpacing.lg, color: hunarColors.border),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    quote != null
                        ? 'Quote: ₹${quote['estimated_cost']}'
                        : 'Awaiting quote',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: quote != null
                          ? hunarColors.goldText
                          : hunarColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (status == 'completed' && review == null)
                  TextButton.icon(
                    onPressed: () => _openReviewSheet(req),
                    icon: const Icon(Icons.star_rounded, size: 17),
                    label: const Text('Rate Service'),
                  )
                else if (status == 'completed' && review != null)
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: hunarColors.goldText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Rated ${review['rating']}/5',
                        style: textTheme.labelSmall?.copyWith(
                          color: hunarColors.goldText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                else if (status == 'accepted')
                  TextButton.icon(
                    onPressed: () => _markCompleted(requestId),
                    icon: Icon(
                      Icons.task_alt_rounded,
                      size: 16,
                      color: hunarColors.success,
                    ),
                    label: Text(
                      'Mark Done',
                      style: textTheme.labelLarge?.copyWith(
                        color: hunarColors.success,
                      ),
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatQuoteScreen(request: req),
                        ),
                      );
                      _fetchRequests();
                    },
                    icon: const Icon(Icons.chat_bubble_outline, size: 15),
                    label: const Text('Open Chat'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSteps(
    BuildContext context,
    TextTheme textTheme,
    int currentStep,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;
    const labels = ['Requested', 'Quoted', 'Accepted', 'Done'];
    return Row(
      children: List.generate(labels.length, (i) {
        final reached = i <= currentStep;
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: reached
                            ? AppColors.accent
                            : hunarColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: reached
                            ? colorScheme.onSurface
                            : hunarColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (i < labels.length - 1) const SizedBox(width: 6),
            ],
          ),
        );
      }),
    );
  }
}

class _ReviewBottomSheet extends StatefulWidget {
  final Map<String, dynamic> request;
  const _ReviewBottomSheet({required this.request});

  @override
  State<_ReviewBottomSheet> createState() => _ReviewBottomSheetState();
}

class _ReviewBottomSheetState extends State<_ReviewBottomSheet> {
  final _dio = ApiClient.createDio();
  final _commentController = TextEditingController();

  static const List<String> _tags = [
    'On Time',
    'Clean Work',
    'Fair Price',
    'Polite',
  ];

  int _rating = 5;
  final Set<String> _selectedTags = {};
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    setState(() => _isSubmitting = true);
    final parts = <String>[
      if (_selectedTags.isNotEmpty) _selectedTags.join(', '),
      if (_commentController.text.trim().isNotEmpty)
        _commentController.text.trim(),
    ];

    try {
      await _dio.post(
        '/requests/${widget.request['id']}/review/',
        data: {'rating': _rating, 'comment': parts.join(' — ')},
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Thanks for your review!')));
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(extractAuthError(e))));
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
    final workerName = (widget.request['worker_name'] ?? 'Worker').toString();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.md,
        AppSpacing.screenMargin,
        AppSpacing.lg + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: hunarColors.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Rate Your Experience',
            style: textTheme.labelMedium?.copyWith(color: hunarColors.goldText),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('Rate $workerName', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final starValue = i + 1;
                return IconButton(
                  onPressed: () => setState(() => _rating = starValue),
                  icon: Icon(
                    starValue <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 36,
                    color: starValue <= _rating
                        ? AppColors.accent
                        : hunarColors.textMuted,
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: _tags.map((tag) {
              final active = _selectedTags.contains(tag);
              return FilterChip(
                label: Text(tag),
                selected: active,
                showCheckmark: false,
                selectedColor: hunarColors.accentSoft,
                backgroundColor: hunarColors.surfaceContainer,
                labelStyle: textTheme.labelSmall?.copyWith(
                  color: active ? hunarColors.goldText : colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  side: BorderSide(
                    color: active ? hunarColors.goldText : hunarColors.border,
                  ),
                ),
                onSelected: (_) {
                  setState(() {
                    if (active) {
                      _selectedTags.remove(tag);
                    } else {
                      _selectedTags.add(tag);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _commentController,
            maxLines: 3,
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
            cursorColor: hunarColors.goldText,
            decoration: const InputDecoration(
              hintText: 'Share your experience...',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _isSubmitting ? null : _submitReview,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    )
                  : Text(
                      'Submit Review',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
