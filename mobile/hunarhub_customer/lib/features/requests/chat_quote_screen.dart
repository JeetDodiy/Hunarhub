import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../login/signup_card.dart';

/// Derives full media URL from `ApiClient.baseUrl` without hardcoding hosts.
String? resolveMediaUrl(String? rawPath) {
  if (rawPath == null || rawPath.trim().isEmpty) return null;
  if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
    return rawPath;
  }
  final apiUri = Uri.parse(ApiClient.baseUrl);
  final origin =
      '${apiUri.scheme}://${apiUri.host}${apiUri.hasPort ? ':${apiUri.port}' : ''}';
  return rawPath.startsWith('/') ? '$origin$rawPath' : '$origin/$rawPath';
}

/// Screen 4: Chat & Price Quote screen supporting both Dark Mode and Light Mode.
class ChatQuoteScreen extends StatefulWidget {
  final Map<String, dynamic> request;
  final Map<String, dynamic>? worker;

  const ChatQuoteScreen({super.key, required this.request, this.worker});

  @override
  State<ChatQuoteScreen> createState() => _ChatQuoteScreenState();
}

class _ChatQuoteScreenState extends State<ChatQuoteScreen> {
  final _dio = ApiClient.createDio();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  late Map<String, dynamic> _request;
  List<Map<String, dynamic>> _messages = [];
  bool _isRefreshing = false;
  bool _isActionBusy = false;

  int get _requestId => (_request['id'] as num).toInt();
  String get _storageKey => 'chat_messages_$_requestId';

  @override
  void initState() {
    super.initState();
    _request = Map<String, dynamic>.from(widget.request);
    _loadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List && mounted) {
        setState(() {
          _messages = decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _persistMessages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_messages));
  }

  Future<void> _refreshRequest() async {
    setState(() => _isRefreshing = true);
    try {
      final res = await _dio.get('/requests/');
      if (!mounted) return;
      if (res.data is List) {
        for (final item in res.data as List) {
          if (item is Map<String, dynamic> && item['id'] == _requestId) {
            setState(() => _request = item);
            break;
          }
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not refresh request status.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _sendMessage([String? customText]) async {
    final text = (customText ?? _messageController.text).trim();
    if (text.isEmpty) return;
    if (customText == null) _messageController.clear();

    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';

    setState(() {
      _messages.add({
        'sender': 'customer',
        'text': text,
        'time': '$hour:$minute $period',
      });
    });
    await _persistMessages();

    if (mounted) {
      Future.delayed(AppMotion.fast, () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: AppMotion.standard,
            curve: AppMotion.standardCurve,
          );
        }
      });
    }
  }

  Future<void> _acceptQuote(int quoteId) async {
    if (_isActionBusy) return;
    setState(() => _isActionBusy = true);
    try {
      final res = await _dio.patch('/quotes/$quoteId/accept/');
      if (!mounted) return;
      if (res.data is Map<String, dynamic>) {
        setState(() => _request = res.data as Map<String, dynamic>);
      }
      await _sendMessage('I accepted the quote. Please proceed.');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quote accepted! Booking is now active.')),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(extractAuthError(e))));
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  Future<void> _markCompleted() async {
    if (_isActionBusy) return;
    setState(() => _isActionBusy = true);
    try {
      final res = await _dio.patch('/requests/$_requestId/complete/');
      if (!mounted) return;
      if (res.data is Map<String, dynamic>) {
        setState(() => _request = res.data as Map<String, dynamic>);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Service marked as completed!')),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(extractAuthError(e))));
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  (String, Color) _statusBadge(String status, HunarHubColors hunarColors) {
    return switch (status) {
      'quoted' => ('Quote Received', hunarColors.goldText),
      'accepted' => ('Accepted', hunarColors.success),
      'completed' => ('Completed', hunarColors.success),
      'cancelled' => ('Cancelled', hunarColors.error),
      _ => ('Pending Quote', hunarColors.textMuted),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;
    final workerName =
        (_request['worker_name'] ??
                widget.worker?['user']?['full_name'] ??
                'Worker')
            .toString();
    final categoryName =
        (_request['category_name'] ??
                widget.worker?['category_name'] ??
                'Service')
            .toString();
    final status = (_request['status'] ?? 'pending').toString();
    final (statusText, statusColor) = _statusBadge(status, hunarColors);
    final quote = _request['quote'] as Map<String, dynamic>?;
    final photoUrl = resolveMediaUrl(_request['problem_image']?.toString());

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary,
              child: Text(
                workerName.isNotEmpty ? workerName[0].toUpperCase() : 'W',
                style: textTheme.labelLarge?.copyWith(color: AppColors.accent),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$workerName • $categoryName',
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge,
                  ),
                  Text(
                    'Request #$_requestId',
                    style: textTheme.labelSmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          const ThemeModeToggleButton(),
          IconButton(
            onPressed: _isRefreshing ? null : _refreshRequest,
            icon: _isRefreshing
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: hunarColors.goldText,
                    ),
                  )
                : const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Refresh quote',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: hunarColors.surfaceContainer,
              border: Border(
                bottom: BorderSide(color: hunarColors.borderSubtle),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Quotes & job status sync live. Chat notes are saved on this device.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(fontSize: 11),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs - 1,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    statusText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: hunarColors.goldText,
              backgroundColor: colorScheme.surface,
              onRefresh: _refreshRequest,
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin,
                  vertical: AppSpacing.md,
                ),
                children: [
                  _buildInitialProblemBubble(context, textTheme, photoUrl),
                  const SizedBox(height: AppSpacing.md),
                  if (quote != null) ...[
                    _buildOfficialQuoteCard(context, textTheme, quote, status),
                    const SizedBox(height: AppSpacing.md),
                  ] else if (status == 'pending') ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: hunarColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.hourglass_top_rounded,
                            color: hunarColors.goldText,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm + 4),
                          Expanded(
                            child: Text(
                              'Waiting for $workerName to send an official price quote. Pull down to refresh.',
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  ..._messages.map(
                    (msg) => _buildMessageBubble(context, textTheme, msg),
                  ),
                ],
              ),
            ),
          ),
          // Bottom message composer
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm + 2,
              AppSpacing.md,
              AppSpacing.sm + 2 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(top: BorderSide(color: hunarColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onSubmitted: (_) => _sendMessage(),
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                    cursorColor: hunarColors.goldText,
                    decoration: const InputDecoration(
                      hintText: 'Ask about pricing or problem details...',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Material(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  child: InkWell(
                    onTap: _sendMessage,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.send_rounded,
                        color: AppColors.primary,
                        size: 19,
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

  Widget _buildInitialProblemBubble(
    BuildContext context,
    TextTheme textTheme,
    String? photoUrl,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;
    final description = (_request['problem_description'] ?? '').toString();
    final address = (_request['service_address'] ?? '').toString();
    final preferredTime = (_request['preferred_time'] ?? '').toString();

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: hunarColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (photoUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  photoUrl,
                  width: double.infinity,
                  height: 150,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 80,
                    color: hunarColors.surfaceContainer,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: hunarColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Text(
              description,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            if (address.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: hunarColors.goldText,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      address,
                      style: textTheme.labelSmall?.copyWith(
                        color: hunarColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (preferredTime.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Preferred: $preferredTime',
                style: textTheme.labelSmall?.copyWith(
                  color: hunarColors.goldText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOfficialQuoteCard(
    BuildContext context,
    TextTheme textTheme,
    Map<String, dynamic> quote,
    String status,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;
    final quoteId = (quote['id'] as num).toInt();
    final cost = (quote['estimated_cost'] ?? '0').toString();
    final notes = (quote['worker_notes'] ?? '').toString().trim();
    final isAccepted =
        quote['is_accepted'] == true ||
        status == 'accepted' ||
        status == 'completed';
    final badgeColor = isAccepted ? hunarColors.success : hunarColors.goldText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: badgeColor,
          width: 1.4,
        ),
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
                    color: isAccepted
                        ? hunarColors.success.withValues(alpha: 0.16)
                        : hunarColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAccepted
                            ? Icons.verified_rounded
                            : Icons.receipt_long_rounded,
                        size: 14,
                        color: badgeColor,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          isAccepted ? 'QUOTE ACCEPTED' : 'OFFICIAL PRICE QUOTE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('#HH-$_requestId', style: textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md - 2),
            decoration: BoxDecoration(
              color: hunarColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: hunarColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Estimated Repair Cost', style: textTheme.labelLarge),
                      if (notes.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(notes, style: textTheme.labelSmall),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '₹$cost',
                  style: textTheme.titleLarge?.copyWith(
                    color: hunarColors.goldText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (!isAccepted && status == 'quoted')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.onSurface,
                      side: BorderSide(color: hunarColors.border),
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isActionBusy
                        ? null
                        : () => _sendMessage(
                            'Can we discuss the ₹$cost quote? I have a question about the pricing.',
                          ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Negotiate', maxLines: 1),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _isActionBusy
                          ? null
                          : () => _acceptQuote(quoteId),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Accept Quote ₹$cost',
                          maxLines: 1,
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else if (status == 'accepted')
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isActionBusy ? null : _markCompleted,
                icon: const Icon(
                  Icons.task_alt_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Mark Job Completed',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
          else if (status == 'completed')
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: hunarColors.success,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    'Service completed. Rate this worker in Bookings.',
                    style: textTheme.labelSmall?.copyWith(
                      color: hunarColors.success,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(
    BuildContext context,
    TextTheme textTheme,
    Map<String, dynamic> msg,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hunarColors = context.hunarColors;
    final text = (msg['text'] ?? '').toString();
    final time = (msg['time'] ?? '').toString();
    final bubbleTextColor = isDark ? AppColors.neutral : AppColors.onPrimary;

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        constraints: const BoxConstraints(maxWidth: 290),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md - 2,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? hunarColors.border : AppColors.primary,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              text,
              style: textTheme.bodyMedium?.copyWith(color: bubbleTextColor),
            ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                time,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: AppColors.darkTextMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
