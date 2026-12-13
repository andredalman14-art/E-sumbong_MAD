import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';

class IncidentLocation {
  const IncidentLocation({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String address;
  final double latitude;
  final double longitude;
}

class LocationPicker extends StatefulWidget {
  const LocationPicker({super.key, this.initial, this.searchQuery});

  final IncidentLocation? initial;
  final String? searchQuery;

  @override
  State<LocationPicker> createState() => LocationPickerState();
}

class LocationPickerState extends State<LocationPicker> {
  late final TextEditingController address;
  final MapController map = MapController();
  late LatLng point;
  bool searching = false;
  bool locating = false;
  bool resolving = false;
  List<Map<String, dynamic>> searchResults = [];
  String? searchMessage;
  DateTime _lastGeocode = DateTime.fromMillisecondsSinceEpoch(0);
  int _lookupGeneration = 0;

  static const _barangay = LatLng(7.9073, 125.0920);

  @override
  void initState() {
    super.initState();
    address = TextEditingController(
      text: widget.initial?.address ?? widget.searchQuery ?? '',
    );
    point = widget.initial == null
        ? _barangay
        : LatLng(widget.initial!.latitude, widget.initial!.longitude);
  }

  @override
  void dispose() {
    map.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> _lookup({String? query}) async {
    final generation = ++_lookupGeneration;
    if (DateTime.now().difference(_lastGeocode).inMilliseconds < 1100) {
      await Future<void>.delayed(const Duration(milliseconds: 1100));
    }
    _lastGeocode = DateTime.now();
    if (mounted) setState(() => resolving = true);
    try {
      final uri = query == null
          ? Uri.https('nominatim.openstreetmap.org', '/reverse', {
              'format': 'jsonv2',
              'lat': point.latitude.toString(),
              'lon': point.longitude.toString(),
              'zoom': '18',
              'addressdetails': '1',
            })
          : Uri.https('photon.komoot.io', '/api', {
              'q': '$query, Valencia City, Bukidnon, Philippines',
              'lat': _barangay.latitude.toString(),
              'lon': _barangay.longitude.toString(),
              'zoom': '17',
              'location_bias_scale': '0.1',
              'countrycode': 'PH',
              'limit': '5',
              'lang': 'en',
            });
      final response = await http.get(uri, headers: {
        'User-Agent': 'ESumbongResident/1.0 (barangay complaint reporting app)',
      });
      if (response.statusCode != 200) {
        throw const HttpException('Location lookup failed.');
      }
      final decoded = jsonDecode(response.body);
      if (!mounted || generation != _lookupGeneration) return;
      if (query != null) {
        final features =
            (decoded as Map<String, dynamic>)['features'] as List? ?? const [];
        searchResults = features
            .whereType<Map>()
            .map((feature) => Map<String, dynamic>.from(feature))
            .toList();
        searchMessage = searchResults.isEmpty
            ? 'No matching places found. Try another address or place the pin on the map.'
            : null;
      } else {
        final result = decoded as Map<String, dynamic>;
        address.text = result['display_name']?.toString() ?? address.text;
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error is FormatException
                ? error.message
                : 'Could not look up this location. Enter a landmark manually.')));
      }
    } finally {
      if (mounted && generation == _lookupGeneration) {
        setState(() => resolving = false);
      }
    }
  }

  Future<void> _search() async {
    final query = address.text.trim();
    if (query.isEmpty || searching) return;
    FocusScope.of(context).unfocus();
    setState(() {
      searching = true;
      searchResults = [];
      searchMessage = null;
    });
    await _lookup(query: query);
    if (mounted) setState(() => searching = false);
  }

  String _resultLabel(Map<String, dynamic> result) {
    final properties =
        (result['properties'] as Map?)?.cast<String, dynamic>() ?? {};
    final name = properties['name']?.toString() ?? '';
    final details = [
      properties['housenumber'],
      properties['street'],
      properties['district'],
      properties['city'],
      properties['state'],
    ]
        .where((value) => value != null && value.toString().isNotEmpty)
        .map((value) => value.toString())
        .toList();
    final parts = <String>[if (name.isNotEmpty) name];
    if (details.isNotEmpty && details.join(', ') != name) {
      parts.add(details.join(', '));
    }
    return parts.isEmpty ? 'Selected location' : parts.join(', ');
  }

  void _selectSearchResult(Map<String, dynamic> result) {
    final coordinates = (result['geometry'] as Map?)?['coordinates'] as List?;
    if (coordinates == null || coordinates.length < 2) return;
    final selected = LatLng(
      (coordinates[1] as num).toDouble(),
      (coordinates[0] as num).toDouble(),
    );
    final label = _resultLabel(result);
    setState(() {
      point = selected;
      address.text = label;
      searchResults = [];
      searchMessage = null;
    });
    map.move(selected, 18);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const AuthException(
            'Turn on location services or place the pin manually.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const AuthException(
            'Location permission was not granted. Place the pin manually.');
      }
      final current = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        point = LatLng(current.latitude, current.longitude);
        searchResults = [];
        searchMessage = null;
      });
      map.move(point, 17);
      await _lookup();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error is AuthException
                ? error.message
                : 'Could not get your current location.')));
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final mapHeight = (MediaQuery.sizeOf(context).height * .42)
        .clamp(250.0, 380.0)
        .toDouble();
    return Dialog(
      insetPadding: EdgeInsets.fromLTRB(24, 20, 24, 20 + keyboardInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Confirm location',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            const Text(
                'Search a place, use your location, or tap the map to place the pin.'),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: address,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) {
                        if (searchResults.isNotEmpty || searchMessage != null) {
                          setState(() {
                            searchResults = [];
                            searchMessage = null;
                          });
                        }
                      },
                      onSubmitted: (_) => _search(),
                      decoration: const InputDecoration(
                          labelText: 'Search address or landmark',
                          border: OutlineInputBorder(),
                          isDense: true))),
              IconButton(
                  tooltip: 'Search location',
                  onPressed: searching ? null : _search,
                  icon: searching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.search)),
              IconButton(
                  tooltip: 'Use current location',
                  onPressed: locating ? null : _useCurrentLocation,
                  icon: locating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location)),
            ]),
            if (searchResults.isNotEmpty) ...[
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: searchResults.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final result = searchResults[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.location_on_outlined,
                          color: Colors.deepPurple),
                      title: Text(_resultLabel(result),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () => _selectSearchResult(result),
                    );
                  },
                ),
              ),
            ],
            if (searchMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(searchMessage!,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ),
            const SizedBox(height: 8),
            SizedBox(
              height: mapHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                    mapController: map,
                    options: MapOptions(
                      initialCenter: point,
                      initialZoom: widget.initial == null ? 18 : 17,
                      onTap: (_, position) {
                        setState(() {
                          point = position;
                          searchResults = [];
                          searchMessage = null;
                        });
                        _lookup();
                      },
                    ),
                    children: [
                      TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.baryolink_auth',
                          maxZoom: 19),
                      MarkerLayer(markers: [
                        Marker(
                            point: point,
                            width: 44,
                            height: 48,
                            child: const Icon(Icons.location_pin,
                                size: 42, color: Colors.deepPurple))
                      ]),
                      SimpleAttributionWidget(
                        source: const Text('© OpenStreetMap contributors',
                            style: TextStyle(fontSize: 10)),
                        onTap: () {},
                      ),
                    ]),
              ),
            ),
            if (resolving) const LinearProgressIndicator(),
            const SizedBox(height: 12),
            Text(
                'Pin: ${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel')),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final value = address.text.trim();
                  if (value.isEmpty) return;
                  Navigator.pop(
                    context,
                    IncidentLocation(
                      address: value,
                      latitude: point.latitude,
                      longitude: point.longitude,
                    ),
                  );
                },
                child: const Text('Confirm pin'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
