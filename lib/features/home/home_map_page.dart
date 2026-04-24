import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/location_service.dart';
import '../ride/ride_status_page.dart';

class HomeMapPage extends StatefulWidget {
  const HomeMapPage({super.key});

  @override
  State<HomeMapPage> createState() => _HomeMapPageState();
}

class _HomeMapPageState extends State<HomeMapPage> {
  final LocationService _locationService = LocationService();
  final MapController _mapController = MapController();

  LatLng? currentLatLng;
  LatLng? destinationLatLng;
  double? distanceInKm;

  bool loading = true;
  double surgeMultiplier = 1;
  double demandLevel = 0.5;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _loadLocation();
    await _loadSurge();
  }

  Future<void> _loadLocation() async {
    final position = await _locationService.getCurrentLocation();
    setState(() {
      currentLatLng = LatLng(position.latitude, position.longitude);
      loading = false;
    });
  }

  Future<void> _loadSurge() async {
    final settings = await Supabase.instance.client
        .from('app_settings')
        .select('surge_multiplier')
        .eq('id', 1)
        .single();

    setState(() {
      surgeMultiplier = settings['surge_multiplier'] ?? 1;
    });
  }

  void _onMapTap(LatLng point) {
    const distance = Distance();

    final km = distance.as(
      LengthUnit.Kilometer,
      currentLatLng!,
      point,
    );

    setState(() {
      destinationLatLng = point;
      distanceInKm = km;
    });
  }

  double _calculateFare() {
    const baseFare = 10;
    const perKm = 5;

    if (distanceInKm == null) return 0;

    return (baseFare + distanceInKm! * perKm) * surgeMultiplier;
  }

  Color demandColor() {
    if (demandLevel < 0.4) return Colors.green;
    if (demandLevel < 0.8) return Colors.orange;
    return Colors.red;
  }

  Future<bool> checkWomenMode() async {
    final user = Supabase.instance.client.auth.currentUser;

    final userData = await Supabase.instance.client
        .from('users')
        .select('gender')
        .eq('id', user!.id)
        .single();

    if (userData['gender'] == 'female') {
      return true;
    }

    return true;
  }

  Future<void> _requestRide() async {
    final allowed = await checkWomenMode();
    if (!allowed) return;

    final user = Supabase.instance.client.auth.currentUser;

    final response = await Supabase.instance.client
        .from('rides')
        .insert({
          'customer_id': user!.id,
          'pickup_lat': currentLatLng!.latitude,
          'pickup_lng': currentLatLng!.longitude,
          'drop_lat': destinationLatLng!.latitude,
          'drop_lng': destinationLatLng!.longitude,
          'distance_km': distanceInKm,
          'estimated_fare': _calculateFare(),
          'status': 'requested',
        })
        .select()
        .single();

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RideStatusPage(rideId: response['id']),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: currentLatLng!,
              initialZoom: 16,
              onTap: (tapPosition, point) {
                _onMapTap(point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: currentLatLng!,
                    width: 50,
                    height: 50,
                    child: const Icon(Icons.my_location),
                  ),
                  if (destinationLatLng != null)
                    Marker(
                      point: destinationLatLng!,
                      width: 50,
                      height: 50,
                      child: const Icon(Icons.location_pin),
                    ),
                ],
              ),
            ],
          ),
          if (distanceInKm != null)
            Positioned(
              bottom: 30,
              left: 20,
              right: 20,
              child: Column(
                children: [
                  Container(
                    height: 6,
                    color: demandColor(),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _requestRide,
                    child: Text(
                      "طلب رحلة - ${_calculateFare().toStringAsFixed(0)} جنيه",
                    ),
                  ),
                ],
              ),
            )
        ],
      ),
    );
  }
}
