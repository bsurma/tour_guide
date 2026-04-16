import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/tour_stop.dart';
import 'tour_map_screen.dart';

class TourPreviewScreen extends StatefulWidget {
  final Position initialPosition;
  final List<TourStop> tourStops;

  const TourPreviewScreen({
    Key? key,
    required this.initialPosition,
    required this.tourStops,
  }) : super(key: key);

  @override
  _TourPreviewScreenState createState() => _TourPreviewScreenState();
}

class _TourPreviewScreenState extends State<TourPreviewScreen> {
  @override
  Widget build(BuildContext context) {
    final bgKeyword = widget.tourStops.isNotEmpty ? widget.tourStops.first.name.split(' ').first : 'city';
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Your Itinerary', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // Dynamic Background Image
          Positioned.fill(
            child: Image.network(
              'https://loremflickr.com/800/1200/${Uri.encodeComponent(bgKeyword)}/all',
              fit: BoxFit.cover,
            ),
          ),
          // Darken Overlay (no blur)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.4),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: widget.tourStops.length,
                    itemBuilder: (context, index) {
                      final stop = widget.tourStops[index];
                      // Just grab the first word for the thumbnail to ensure broadly matching images
                      final thumbKeyword = stop.name.split(' ').first.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
                      return Container(
                        margin: EdgeInsets.only(bottom: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withOpacity(0.2)),
                              ),
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  'https://loremflickr.com/100/100/$thumbKeyword/all',
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    width: 60,
                                    height: 60,
                                    color: Colors.blueAccent.withOpacity(0.5),
                                    child: Center(child: Text('${index + 1}', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                                  ),
                                ),
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stop.name,
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      stop.description,
                                      style: TextStyle(fontSize: 14, color: Colors.white70),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 56),
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      )
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TourMapScreen(
                            initialPosition: widget.initialPosition,
                            tourStops: widget.tourStops,
                          ),
                        ),
                      );
                    },
                    icon: Icon(Icons.directions_walk),
                    label: Text('Start Walking Tour', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}
