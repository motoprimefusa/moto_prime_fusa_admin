import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Para GeoPoint

class MapPickerWidget extends StatefulWidget {
  final GeoPoint initialLocation;
  final Function(LatLng) onLocationChanged;

  const MapPickerWidget({
    super.key,
    required this.initialLocation,
    required this.onLocationChanged,
  });

  @override
  State<MapPickerWidget> createState() => _MapPickerWidgetState();
}

class _MapPickerWidgetState extends State<MapPickerWidget> {
  late LatLng _currentLocation;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    // Convertir GeoPoint a LatLng
    _currentLocation = LatLng(
      widget.initialLocation.latitude,
      widget.initialLocation.longitude,
    );
    
    // Si la ubicación inicial es (0,0), centramos en Fusagasugá por defecto
    if (_currentLocation.latitude == 0 && _currentLocation.longitude == 0) {
      _currentLocation = const LatLng(4.3431, -74.3703); // Centro de Fusa (aprox)
    }

    _updateMarker();
  }

  void _updateMarker() {
    _markers = {
      Marker(
        markerId: const MarkerId("selectedLocation"),
        position: _currentLocation,
        draggable: true,
        infoWindow: const InfoWindow(
          title: "Ubicación del Comercio",
          snippet: "Arrastra el pin para ajustar",
        ),
        onDragEnd: (newPosition) {
          setState(() {
            _currentLocation = newPosition;
          });
          widget.onLocationChanged(_currentLocation);
        },
      )
    };
  }

  void _onMapTapped(LatLng newPosition) {
    setState(() {
      _currentLocation = newPosition;
      _updateMarker();
    });
    widget.onLocationChanged(_currentLocation);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300, // Altura fija para el mapa en el modal
      child: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: _currentLocation,
          zoom: 15,
        ),
        markers: _markers,
        onTap: _onMapTapped,
        mapType: MapType.normal,
        myLocationButtonEnabled: true,
      ),
    );
  }
}