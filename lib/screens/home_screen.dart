import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';
import '../services/ai_service.dart';
import '../models/tour_stop.dart';
import 'tour_preview_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final LocationService _locationService = LocationService();
  final AIService _aiService = AIService();
  final TextEditingController _cityController = TextEditingController();
  
  bool _isLoading = false;
  String? _errorMessage;

  // Background Rotation
  int _currentImageIndex = 0;
  Timer? _timer;
  final List<String> _bgImages = [
    'https://images.unsplash.com/photo-1499856871958-5b9627545d1a?q=80&w=2020&auto=format&fit=crop', // Paris
    'https://images.unsplash.com/photo-1543783207-ec64e4d95325?q=80&w=2070&auto=format&fit=crop', // Madrid
    'https://images.unsplash.com/photo-1513635269975-59663e0ac1ad?q=80&w=2070&auto=format&fit=crop', // London
    'https://images.unsplash.com/photo-1496442226666-8d4d0e62e6e9?q=80&w=2070&auto=format&fit=crop', // NYC
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 8), (Timer timer) {
      setState(() {
        _currentImageIndex = (_currentImageIndex + 1) % _bgImages.length;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (var url in _bgImages) {
      precacheImage(NetworkImage(url), context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _startTour({Position? position, String? city}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      Position? targetPosition = position;
      if (city != null && city.isNotEmpty) {
        targetPosition = await _locationService.getCoordinatesFromCity(city);
        if (targetPosition == null) {
          throw Exception('Could not find coordinates for \$city');
        }
      } else if (targetPosition == null) {
        targetPosition = await _locationService.getCurrentLocation();
      }

      final tourStops = await _aiService.generateTour(
        targetPosition.latitude, 
        targetPosition.longitude
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TourPreviewScreen(
              initialPosition: targetPosition!,
              tourStops: tourStops,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Carousel
          Positioned.fill(
             child: AnimatedSwitcher(
               duration: Duration(seconds: 2),
               transitionBuilder: (Widget child, Animation<double> animation) {
                 return FadeTransition(opacity: animation, child: child);
               },
               child: TweenAnimationBuilder<double>(
                 key: ValueKey<int>(_currentImageIndex),
                 tween: Tween<double>(begin: 1.0, end: 1.15),
                 duration: Duration(seconds: 10),
                 builder: (context, scale, child) {
                   return Transform.scale(
                     scale: scale,
                     child: child,
                   );
                 },
                 child: Image.network(
                   _bgImages[_currentImageIndex],
                   fit: BoxFit.cover,
                   width: double.infinity,
                   height: double.infinity,
                 ),
               ),
             ),
          ),
          
          // Dark Overlay
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.4)),
          ),

          // Main Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.explore_outlined, size: 80, color: Colors.white),
                      SizedBox(height: 16),
                      Text(
                        'Wanderlust',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        'Discover the world, one step at a time.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white70,
                        ),
                      ),
                      SizedBox(height: 48),
                      
                      // Glassmorphic Card
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white.withOpacity(0.2)),
                            ),
                            child: _isLoading
                              ? Column(
                                  children: [
                                    CircularProgressIndicator(color: Colors.white),
                                    SizedBox(height: 16),
                                    Text('Curating your customized tour...', style: TextStyle(color: Colors.white)),
                                  ],
                                )
                              : Column(
                                  children: [
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: Size(double.infinity, 56),
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black87,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        )
                                      ),
                                      onPressed: () => _startTour(),
                                      icon: Icon(Icons.my_location),
                                      label: Text('Use Current Location', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    ),
                                    SizedBox(height: 20),
                                    Row(
                                      children: [
                                        Expanded(child: Divider(color: Colors.white54)),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                          child: Text('OR', style: TextStyle(color: Colors.white70)),
                                        ),
                                        Expanded(child: Divider(color: Colors.white54)),
                                      ],
                                    ),
                                    SizedBox(height: 20),
                                    TextField(
                                      controller: _cityController,
                                      style: TextStyle(color: Colors.white),
                                      decoration: InputDecoration(
                                        hintText: 'Enter a City',
                                        hintStyle: TextStyle(color: Colors.white54),
                                        filled: true,
                                        fillColor: Colors.black.withOpacity(0.2),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(16),
                                          borderSide: BorderSide.none,
                                        ),
                                        prefixIcon: Icon(Icons.location_city, color: Colors.white54),
                                      ),
                                    ),
                                    SizedBox(height: 16),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: Size(double.infinity, 56),
                                        backgroundColor: Colors.blueAccent,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        )
                                      ),
                                      onPressed: () {
                                        if (_cityController.text.isNotEmpty) {
                                          _startTour(city: _cityController.text);
                                        }
                                      },
                                      child: Text('Search City', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    ),
                                    if (_errorMessage != null) ...[
                                      SizedBox(height: 24),
                                      Container(
                                        width: double.infinity,
                                        padding: EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.red.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                                        ),
                                        child: Text(
                                          _errorMessage!,
                                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                          textAlign: TextAlign.center,
                                        ),
                                      )
                                    ]
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ],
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
