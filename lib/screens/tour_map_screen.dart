import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/tour_stop.dart';
import '../services/routing_service.dart';

class TourMapScreen extends StatefulWidget {
  final Position initialPosition;
  final List<TourStop> tourStops;

  const TourMapScreen({
    Key? key,
    required this.initialPosition,
    required this.tourStops,
  }) : super(key: key);

  @override
  _TourMapScreenState createState() => _TourMapScreenState();
}

class _TourMapScreenState extends State<TourMapScreen> {
  late MapController _mapController;
  StreamSubscription<Position>? _positionStreamSubscription;
  LatLng? _currentLocation;
  
  int _currentDestinationIndex = 0; // Actual target destination
  int _browsingIndex = 0; // The destination currently viewed in the panel
  Set<int> _visitedIndices = {};

  final RoutingService _routingService = RoutingService();
  List<LatLng> _activeRoutePoints = [];
  bool _isRouting = false;

  bool _isPanelExpanded = false;
  final Distance _distanceCalc = Distance();

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _currentLocation = LatLng(
        widget.initialPosition.latitude, widget.initialPosition.longitude);
    _startLocationUpdates();
  }

  void _startLocationUpdates() {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 10,
    );

    _positionStreamSubscription =
        Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((Position position) {
      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _checkGeofences();
        });
      }
    });
  }

  void _checkGeofences() {
    if (_currentDestinationIndex >= widget.tourStops.length) return;
    if (_currentLocation == null) return;

    final targetStop = widget.tourStops[_currentDestinationIndex];
    final targetLatLng = LatLng(targetStop.latitude, targetStop.longitude);

    final double distanceInMeters =
        _distanceCalc.as(LengthUnit.Meter, _currentLocation!, targetLatLng);

    if (distanceInMeters <= 50.0 && !_visitedIndices.contains(_currentDestinationIndex)) {
      _visitedIndices.add(_currentDestinationIndex);
      _showAttractionInfo(targetStop, _currentDestinationIndex);
      setState(() {
        _currentDestinationIndex++;
        // Automatically jump the browser to next stop
        _browsingIndex = _currentDestinationIndex < widget.tourStops.length 
            ? _currentDestinationIndex 
            : _currentDestinationIndex - 1;
      });
      _panMapToBrowsing();
    }
  }

  void _showAttractionInfo(TourStop stop, int index) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            "You've arrived at \${stop.name}!",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text("Expand your panel to read more about this location!"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("Continue"),
            ),
          ],
        );
      },
    );
  }

  void _panMapToBrowsing() {
    if (_browsingIndex >= 0 && _browsingIndex < widget.tourStops.length) {
      final stop = widget.tourStops[_browsingIndex];
      _mapController.move(LatLng(stop.latitude, stop.longitude), 16.0);
    }
  }

  void _previousStop() {
    if (_browsingIndex > 0) {
      setState(() {
        _browsingIndex--;
        _activeRoutePoints.clear(); // Clear route when browsing away
      });
      _panMapToBrowsing();
    }
  }

  void _nextStop() {
    if (_browsingIndex < widget.tourStops.length - 1) {
      setState(() {
        _browsingIndex++;
        _activeRoutePoints.clear(); // Clear route when browsing away
      });
      _panMapToBrowsing();
    }
  }
  
  Future<void> _startNavigation() async {
    if (_currentLocation == null) return;
    
    setState(() {
      _isRouting = true;
    });

    final targetStop = widget.tourStops[_browsingIndex];
    final route = await _routingService.getWalkingRoute(
        _currentLocation!, LatLng(targetStop.latitude, targetStop.longitude));

    if (route != null && route.isNotEmpty) {
      setState(() {
        _activeRoutePoints = route;
        _isRouting = false;
      });
      _mapController.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(route),
        padding: EdgeInsets.all(50),
      ));
    } else {
      setState(() {
        _isRouting = false;
      });
    }
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    List<LatLng> routePoints = widget.tourStops
        .map((stop) => LatLng(stop.latitude, stop.longitude))
        .toList();
        
    final screenSize = MediaQuery.of(context).size;
    final mapHeight = _isPanelExpanded ? screenSize.height * 0.3 : screenSize.height * 0.75;
    final browsedStop = widget.tourStops[_browsingIndex];
    final thumbKeyword = browsedStop.name.split(' ').first.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('Active Tour', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Column(
        children: [
          // Map Section
          AnimatedContainer(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            height: mapHeight,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentLocation ?? routePoints.first,
                    initialZoom: 15.0,
                  ),
                  children: [
                    TileLayer(
                      // Using CartoDB Dark Matter for a clean dark map look
                      urlTemplate: 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.antigravity.tourguide',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: routePoints,
                          color: Colors.blueAccent.withOpacity(0.5),
                          strokeWidth: 4.0,
                        ),
                        if (_activeRoutePoints.isNotEmpty)
                          Polyline(
                            points: _activeRoutePoints,
                            color: Colors.greenAccent[400] ?? Colors.greenAccent,
                            strokeWidth: 6.0,
                          ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        if (_currentLocation != null)
                          Marker(
                            point: _currentLocation!,
                            width: 40,
                            height: 40,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.blueAccent.withOpacity(0.3),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.my_location, color: Colors.blueAccent, size: 24),
                            ),
                          ),
                        for (int i = 0; i < widget.tourStops.length; i++)
                          Marker(
                            point: LatLng(widget.tourStops[i].latitude, widget.tourStops[i].longitude),
                            width: i == _browsingIndex ? 60 : 40,
                            height: i == _browsingIndex ? 60 : 40,
                            child: AnimatedContainer(
                              duration: Duration(milliseconds: 300),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)],
                                color: i == _browsingIndex 
                                    ? Colors.blueAccent 
                                    : (i < _currentDestinationIndex ? Colors.green : Colors.grey[800]),
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.location_on,
                                  color: Colors.white,
                                  size: i == _browsingIndex ? 30 : 20,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: FloatingActionButton(
                    mini: true,
                    backgroundColor: Colors.white.withOpacity(0.9),
                    child: Icon(Icons.my_location, color: Colors.black87),
                    onPressed: () {
                      if (_currentLocation != null) {
                        _mapController.move(_currentLocation!, 15.0);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          
          // Expandable Bottom Panel
          Expanded(
            child: GestureDetector(
              onVerticalDragUpdate: (details) {
                if (details.delta.dy < -10 && !_isPanelExpanded) {
                  setState(() => _isPanelExpanded = true);
                } else if (details.delta.dy > 10 && _isPanelExpanded) {
                  setState(() => _isPanelExpanded = false);
                }
              },
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Color(0xFF1E1E1E), // Solid dark grey background
                  boxShadow: [
                    BoxShadow(color: Colors.black45, blurRadius: 15, offset: Offset(0, -5))
                  ],
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  children: [
                    // Handle and Header
                    InkWell(
                      onTap: () {
                        setState(() {
                          _isPanelExpanded = !_isPanelExpanded;
                        });
                      },
                      child: Column(
                        children: [
                          SizedBox(height: 12),
                          Container(
                            width: 40,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white54,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.arrow_back_ios, color: _browsingIndex > 0 ? Colors.white : Colors.white24),
                                  onPressed: _previousStop,
                                ),
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        'Stop ${_browsingIndex + 1} of ${widget.tourStops.length}',
                                        style: TextStyle(fontSize: 12, color: Colors.blueAccent, fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        browsedStop.name,
                                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.arrow_forward_ios, color: _browsingIndex < widget.tourStops.length - 1 ? Colors.white : Colors.white24),
                                  onPressed: _nextStop,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 12),
                          // Navigate Button
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.greenAccent[700],
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8)
                            ),
                            onPressed: _isRouting ? null : _startNavigation,
                            icon: _isRouting 
                                ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Icon(Icons.directions_walk),
                            label: Text('Navigate Here', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          SizedBox(height: 8),
                          Divider(height: 1, color: Colors.white24),
                        ],
                      ),
                    ),
                    
                    // Body (always visible to some degree)
                    Expanded(
                      child: SingleChildScrollView(
                        physics: _isPanelExpanded ? const BouncingScrollPhysics() : const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(24, 16, 24, _isPanelExpanded ? 40 : 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              browsedStop.description,
                              style: TextStyle(fontSize: 16, height: 1.6, color: Colors.white70),
                              maxLines: _isPanelExpanded ? null : 3,
                              overflow: _isPanelExpanded ? TextOverflow.visible : TextOverflow.fade,
                            ),
                            if (!_isPanelExpanded) ...[
                              SizedBox(height: 8),
                              Center(
                                child: Text('Tap to expand full guide & photos', 
                                  style: TextStyle(color: Colors.blueAccent, fontSize: 12, fontWeight: FontWeight.bold)
                                )
                              )
                            ],
                            if (_isPanelExpanded) ...[
                              SizedBox(height: 32),
                              Text('GALLERY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5, color: Colors.white54)),
                              SizedBox(height: 16),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: BouncingScrollPhysics(),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Image.network(
                                        'https://loremflickr.com/400/300/${thumbKeyword}/1',
                                        width: 280, height: 180, fit: BoxFit.cover,
                                      ),
                                    ),
                                    SizedBox(width: 16),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Image.network(
                                        'https://loremflickr.com/400/300/${thumbKeyword}/2',
                                        width: 280, height: 180, fit: BoxFit.cover,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ]
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
