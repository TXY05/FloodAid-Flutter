// ignore_for_file: use_build_context_synchronously

import 'package:floodaid_flutter/model/shelter_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/data_services.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  MapLibreMapController? mapController;

  List<Shelter> shelters = [];

  static const LatLng _center = LatLng(3.187308, 101.703697);

  bool _locationPermissionGranted = false;
  LatLng? _userLocation;
  bool _styleLoaded = false;

  static const String _mapTilerKey = '1FfYyG3aDzW1zudFRKm9';

  static const String _mapStyle =
      'https://api.maptiler.com/maps/01a02b5d-05b0-7771-8e67-8796c34c38da/style.json'
      '?key=$_mapTilerKey';

  @override
  void initState() {
    super.initState();
    loadShelters();
    _requestLocationPermission();
  }

  Future<void> loadShelters() async {
    final data = await FloodDataService.getAllShelters();

    if (!mounted) return;

    setState(() {
      shelters = data;
    });

    if (_styleLoaded) {
      await _addShelterMarkers();
    }
  }

  Future<void> _locateMe() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable location services.')),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission is required.')),
        );
        return;
      }

      setState(() {
        _locationPermissionGranted = true;
      });

      Position? position = await Geolocator.getLastKnownPosition();

      if (position != null && mapController != null) {
        final userLocation = LatLng(position.latitude, position.longitude);

        await mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(userLocation, 14.0),
        );
      }

      final freshPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      if (!mounted || mapController == null) return;

      final freshLocation = LatLng(
        freshPosition.latitude,
        freshPosition.longitude,
      );

      await mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(freshLocation, 14.0),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to get your location.')),
      );
    }
  }

  Future<void> _requestLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
      ),
    );

    if (!mounted) return;

    setState(() {
      _locationPermissionGranted = true;

      _userLocation = LatLng(position.latitude, position.longitude);
    });

    if (mapController != null) {
      await mapController!.animateCamera(
        CameraUpdate.newLatLng(_userLocation!),
      );
    }
  }

  void _onMapCreated(MapLibreMapController controller) {
    mapController = controller;

    controller.onSymbolTapped.add(_onSymbolTapped);
  }

  Future<void> _onStyleLoaded() async {
    _styleLoaded = true;

    await _addMarkerImage();
    await _addShelterMarkers();
  }

  Future<void> _addMarkerImage() async {
    final controller = mapController;

    if (controller == null) return;

    final ByteData bytes = await rootBundle.load('assets/marker.png');

    final Uint8List imageBytes = bytes.buffer.asUint8List();

    await controller.addImage('shelter-marker', imageBytes);
  }

  Future<void> _addShelterMarkers() async {
    final controller = mapController;

    if (controller == null || !_styleLoaded) {
      return;
    }

    await controller.clearSymbols();

    for (final shelter in shelters) {
      await controller.addSymbol(
        SymbolOptions(
          geometry: LatLng(shelter.latitude, shelter.longitude),
          iconImage: 'shelter-marker',
          iconSize: 0.5,
        ),
        {'shelterId': shelter.id.toString()},
      );
    }
  }

  void _onSymbolTapped(Symbol symbol) {
    final shelterId = symbol.data?['shelterId'];

    if (shelterId == null) {
      return;
    }

    final shelter = shelters.firstWhere(
      (shelter) => shelter.id.toString() == shelterId.toString(),
    );

    _showShelterBottomSheet(shelter);
  }

  void _showShelterBottomSheet(Shelter shelter) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                shelter.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                "Capacity: ${shelter.capacity} pax",
                style: const TextStyle(
                  fontSize: 20,
                  // fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on),
                  const SizedBox(width: 8),
                  Expanded(child: Text(shelter.address)),
                ],
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);

                    openGoogleMaps(shelter.address, shelter.name);
                  },
                  icon: const Icon(Icons.directions),
                  label: const Text('Get Directions'),
                ),
              ),

              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> openGoogleMaps(String address, String name) async {
    final query = Uri.encodeComponent('$name, $address');

    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$query',
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shelter Map'), elevation: 2),
      body: Stack(
        children: [
          MapLibreMap(
            styleString: _mapStyle,
            initialCameraPosition: CameraPosition(
              target: _userLocation ?? _center,
              zoom: 12.0,
            ),
            myLocationEnabled: _locationPermissionGranted,
            onMapCreated: _onMapCreated,
            onStyleLoadedCallback: _onStyleLoaded,
          ),
          Positioned(
            right: 16,
            bottom: 24,
            child: FloatingActionButton(
              onPressed: _locateMe,
              child: const Icon(Icons.my_location),
            ),
          ),
        ],
      ),
    );
  }
}
