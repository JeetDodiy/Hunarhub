import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';

/// Returned result when the user confirms a service address & map pin.
class PickedAddressResult {
  final String formattedAddress;
  final String city;
  final double? latitude;
  final double? longitude;
  final bool includeMapLink;

  const PickedAddressResult({
    required this.formattedAddress,
    required this.city,
    this.latitude,
    this.longitude,
    this.includeMapLink = true,
  });

  /// Full text sent to `service_address` on the backend so helpers can see
  /// both the edited address and the exact map coordinates link.
  String get fullAddressWithPin {
    if (includeMapLink && latitude != null && longitude != null) {
      final lat = latitude!.toStringAsFixed(6);
      final lng = longitude!.toStringAsFixed(6);
      return '$formattedAddress\nMap: https://www.google.com/maps?q=$lat,$lng';
    }
    return formattedAddress;
  }
}

/// Interactive OpenStreetMap slippy-tile pin picker with Nominatim search,
/// reverse-geocoding auto-fill, and fully editable address fields.
/// Requires zero third-party API keys and works on Chrome web & Android.
class MapAddressPickerScreen extends StatefulWidget {
  final String initialAddress;
  final String initialCity;
  final double? initialLat;
  final double? initialLng;

  const MapAddressPickerScreen({
    super.key,
    required this.initialAddress,
    required this.initialCity,
    this.initialLat,
    this.initialLng,
  });

  @override
  State<MapAddressPickerScreen> createState() => _MapAddressPickerScreenState();
}

class _MapAddressPickerScreenState extends State<MapAddressPickerScreen> {
  static const double _tileSize = 256.0;
  final Dio _geoDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      headers: const {'User-Agent': 'HunarHubCustomerApp/1.0'},
    ),
  );

  final _searchController = TextEditingController();
  final _streetController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _cityController = TextEditingController();

  // Default falls back to saved coords or geocoded city name on open.
  double _lat = 22.3039;
  double _lng = 70.8022;
  int _zoom = 15;

  bool _isGeocoding = false;
  bool _isSearching = false;
  bool _includeMapLink = true;
  String? _statusMessage;
  List<Map<String, dynamic>> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _streetController.text = _stripMapLine(widget.initialAddress);
    _cityController.text = widget.initialCity;
    if (widget.initialLat != null && widget.initialLng != null) {
      _lat = widget.initialLat!;
      _lng = widget.initialLng!;
    } else if (widget.initialCity.trim().isNotEmpty) {
      _centerOnCity(widget.initialCity.trim());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _streetController.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _geoDio.close();
    super.dispose();
  }

  String _stripMapLine(String raw) {
    final lines = raw.split('\n');
    return lines
        .where((line) => !line.trimLeft().startsWith('Map:'))
        .join(', ')
        .trim();
  }

  Future<void> _centerOnCity(String city) async {
    try {
      final res = await _geoDio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {'q': city, 'format': 'json', 'limit': 1},
      );
      if (!mounted) return;
      if (res.data is List && (res.data as List).isNotEmpty) {
        final item = (res.data as List).first as Map<String, dynamic>;
        final lat = double.tryParse(item['lat']?.toString() ?? '');
        final lon = double.tryParse(item['lon']?.toString() ?? '');
        if (lat != null && lon != null) {
          setState(() {
            _lat = lat;
            _lng = lon;
          });
        }
      }
    } catch (_) {
      // Keep default coordinates silently when offline.
    }
  }

  Future<void> _searchPlaces() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSearching = true;
      _statusMessage = null;
      _searchResults = [];
    });
    try {
      final res = await _geoDio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'format': 'json',
          'addressdetails': 1,
          'limit': 5,
        },
      );
      if (!mounted) return;
      if (res.data is List) {
        final list = (res.data as List)
            .whereType<Map<String, dynamic>>()
            .toList();
        setState(() {
          _searchResults = list;
          if (list.isEmpty) {
            _statusMessage = 'No matching places found. Try a broader query.';
          }
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Could not reach map search. You can still type your address below.';
      });
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _selectSearchResult(Map<String, dynamic> item) {
    final lat = double.tryParse(item['lat']?.toString() ?? '');
    final lon = double.tryParse(item['lon']?.toString() ?? '');
    setState(() {
      if (lat != null && lon != null) {
        _lat = lat;
        _lng = lon;
        _zoom = 16;
      }
      _searchResults = [];
      _applyNominatimAddress(item);
    });
  }

  Future<void> _autoFillFromPin() async {
    setState(() {
      _isGeocoding = true;
      _statusMessage = null;
    });
    try {
      final res = await _geoDio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': _lat,
          'lon': _lng,
          'format': 'json',
          'addressdetails': 1,
        },
      );
      if (!mounted) return;
      if (res.data is Map<String, dynamic>) {
        setState(() {
          _applyNominatimAddress(res.data as Map<String, dynamic>);
          _statusMessage = 'Address auto-filled from pin. Edit freely below.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Auto-fill unavailable offline. Enter your address manually below.';
      });
    } finally {
      if (mounted) setState(() => _isGeocoding = false);
    }
  }

  void _applyNominatimAddress(Map<String, dynamic> data) {
    final addr = (data['address'] is Map<String, dynamic>)
        ? data['address'] as Map<String, dynamic>
        : <String, dynamic>{};

    final streetParts = <String>[
      if (addr['house_number'] != null) addr['house_number'].toString(),
      if (addr['road'] != null) addr['road'].toString(),
      if (addr['neighbourhood'] != null) addr['neighbourhood'].toString(),
    ];
    final landmarkParts = <String>[
      if (addr['suburb'] != null) addr['suburb'].toString(),
      if (addr['county'] != null) addr['county'].toString(),
      if (addr['postcode'] != null) addr['postcode'].toString(),
    ];
    final city =
        (addr['city'] ?? addr['town'] ?? addr['village'] ?? addr['state_district'] ?? _cityController.text)
            .toString();

    if (streetParts.isNotEmpty) {
      _streetController.text = streetParts.join(', ');
    } else if (data['display_name'] != null) {
      _streetController.text = data['display_name'].toString();
    }
    if (landmarkParts.isNotEmpty) {
      _landmarkController.text = landmarkParts.join(', ');
    }
    if (city.trim().isNotEmpty) {
      _cityController.text = city.trim();
    }
  }

  // Slippy-map coordinate math (Web Mercator)
  double _lngToWorldX(double lng, int zoom) {
    return (lng + 180.0) / 360.0 * math.pow(2, zoom) * _tileSize;
  }

  double _latToWorldY(double lat, int zoom) {
    final rad = lat.clamp(-85.0511, 85.0511) * math.pi / 180.0;
    final n = math.pow(2, zoom).toDouble();
    return (1.0 - math.log(math.tan(rad) + 1.0 / math.cos(rad)) / math.pi) /
        2.0 *
        n *
        _tileSize;
  }

  double _worldXToLng(double worldX, int zoom) {
    final maxWorld = math.pow(2, zoom) * _tileSize;
    return (worldX / maxWorld * 360.0) - 180.0;
  }

  double _worldYToLat(double worldY, int zoom) {
    final maxWorld = math.pow(2, zoom) * _tileSize;
    final n = math.pi - 2.0 * math.pi * worldY / maxWorld;
    final expN = math.exp(n);
    final expNegN = math.exp(-n);
    final sinhN = (expN - expNegN) / 2.0;
    return 180.0 / math.pi * math.atan(sinhN);
  }

  void _panBy(Offset delta) {
    final wx = _lngToWorldX(_lng, _zoom) - delta.dx;
    final wy = _latToWorldY(_lat, _zoom) - delta.dy;
    setState(() {
      _lng = _worldXToLng(wx, _zoom).clamp(-180.0, 180.0);
      _lat = _worldYToLat(wy, _zoom).clamp(-85.0, 85.0);
    });
  }

  Future<void> _confirmAddress() async {
    final street = _streetController.text.trim();
    final landmark = _landmarkController.text.trim();
    final city = _cityController.text.trim().isEmpty
        ? widget.initialCity
        : _cityController.text.trim();

    if (street.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please auto-fill or enter your street address.'),
        ),
      );
      return;
    }

    final parts = <String>[
      street,
      if (landmark.isNotEmpty) landmark,
      if (city.isNotEmpty && !street.toLowerCase().contains(city.toLowerCase()))
        city,
    ];
    final formatted = parts.join(', ');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_address', formatted);
    await prefs.setString('user_city', city);
    await prefs.setDouble('user_lat', _lat);
    await prefs.setDouble('user_lng', _lng);

    if (!mounted) return;
    Navigator.of(context).pop(
      PickedAddressResult(
        formattedAddress: formatted,
        city: city,
        latitude: _lat,
        longitude: _lng,
        includeMapLink: _includeMapLink,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDim,
        shape: const Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
        title: Text('Pick Address on Map', style: textTheme.titleLarge),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenMargin,
              AppSpacing.md,
              AppSpacing.screenMargin,
              AppSpacing.sm,
            ),
            child: TextField(
              controller: _searchController,
              onSubmitted: (_) => _searchPlaces(),
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
              cursorColor: AppColors.accent,
              decoration: InputDecoration(
                fillColor: AppColors.surface,
                hintText: 'Search area, road, landmark or city...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.accent,
                          ),
                        ),
                      )
                    : IconButton(
                        onPressed: _searchPlaces,
                        icon: const Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.accent,
                        ),
                      ),
              ),
            ),
          ),
          if (_searchResults.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenMargin,
              ),
              constraints: const BoxConstraints(maxHeight: 160),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.xl),
                border: Border.all(color: AppColors.border),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.xl),
                clipBehavior: Clip.antiAlias,
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _searchResults.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final item = _searchResults[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.place_outlined,
                        size: 18,
                        color: AppColors.accent,
                      ),
                      title: Text(
                        (item['display_name'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      onTap: () => _selectSearchResult(item),
                    );
                  },
                ),
              ),
            ),
          // Interactive slippy map canvas
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenMargin,
                vertical: AppSpacing.sm,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.xl),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                  ),
                  child: _buildMapViewport(textTheme),
                ),
              ),
            ),
          ),
          // Editable address form
          Expanded(
            flex: 6,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.md,
                AppSpacing.screenMargin,
                AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadii.xl * 1.5),
                ),
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Pin: ${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _isGeocoding ? null : _autoFillFromPin,
                          icon: _isGeocoding
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.accent,
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location_rounded,
                                  size: 16,
                                ),
                          label: const Text('Auto-fill'),
                        ),
                      ],
                    ),
                    if (_statusMessage != null) ...[
                      Text(
                        _statusMessage!,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Text(
                      'House / Flat / Street',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    TextField(
                      controller: _streetController,
                      maxLines: 2,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      cursorColor: AppColors.accent,
                      decoration: const InputDecoration(
                        hintText: 'Flat 402, Shivalik Heights, Main Road',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm + 4),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Landmark / Area',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs + 2),
                              TextField(
                                controller: _landmarkController,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                                cursorColor: AppColors.accent,
                                decoration: const InputDecoration(
                                  hintText: 'Near City Park',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm + 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'City',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs + 2),
                              TextField(
                                controller: _cityController,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                                cursorColor: AppColors.accent,
                                decoration: const InputDecoration(
                                  hintText: 'City',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Material(
                      color: Colors.transparent,
                      child: CheckboxListTile(
                        value: _includeMapLink,
                        onChanged: (v) =>
                            setState(() => _includeMapLink = v ?? true),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: AppColors.accent,
                        checkColor: AppColors.primary,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          'Include map pin link so helper can locate accurately',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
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
                        onPressed: _confirmAddress,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(
                          'Confirm Service Address',
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapViewport(TextTheme textTheme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final vw = constraints.maxWidth;
        final vh = constraints.maxHeight;
        final centerWX = _lngToWorldX(_lng, _zoom);
        final centerWY = _latToWorldY(_lat, _zoom);
        final topLeftWX = centerWX - vw / 2;
        final topLeftWY = centerWY - vh / 2;

        final minTileX = (topLeftWX / _tileSize).floor();
        final maxTileX = ((topLeftWX + vw) / _tileSize).floor();
        final minTileY = (topLeftWY / _tileSize).floor();
        final maxTileY = ((topLeftWY + vh) / _tileSize).floor();
        final maxIndex = math.pow(2, _zoom).toInt();

        final tiles = <Widget>[];
        for (var tx = minTileX; tx <= maxTileX; tx++) {
          for (var ty = minTileY; ty <= maxTileY; ty++) {
            if (ty < 0 || ty >= maxIndex) continue;
            final wrappedX = ((tx % maxIndex) + maxIndex) % maxIndex;
            final url = 'https://tile.openstreetmap.org/$_zoom/$wrappedX/$ty.png';
            tiles.add(
              Positioned(
                left: tx * _tileSize - topLeftWX,
                top: ty * _tileSize - topLeftWY,
                width: _tileSize,
                height: _tileSize,
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.surfaceContainer.withValues(alpha: 0.45),
                  ),
                ),
              ),
            );
          }
        }

        return GestureDetector(
          onPanUpdate: (details) => _panBy(details.delta),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(color: AppColors.surfaceDim),
              ),
              ...tiles,
              // Fixed center location pin
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.accent, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.55),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.accent,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Zoom controls
              Positioned(
                right: AppSpacing.sm + 2,
                top: AppSpacing.sm + 2,
                child: Column(
                  children: [
                    _mapControlButton(
                      Icons.add_rounded,
                      () {
                        if (_zoom < 19) setState(() => _zoom++);
                      },
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _mapControlButton(
                      Icons.remove_rounded,
                      () {
                        if (_zoom > 3) setState(() => _zoom--);
                      },
                    ),
                  ],
                ),
              ),
              // Drag hint badge
              Positioned(
                left: AppSpacing.sm + 2,
                bottom: AppSpacing.sm + 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Drag map to position pin • © OpenStreetMap',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _mapControlButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.primary.withValues(alpha: 0.90),
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 18, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
