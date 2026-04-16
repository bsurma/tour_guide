import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RoutingService {
  /// Fetches a detailed walking path from starting coordinates to ending coordinates.
  /// Uses the public OSRM /foot API profile.
  Future<List<LatLng>?> getWalkingRoute(LatLng start, LatLng end) async {
    try {
      // OSRM coordinates are formatted as {longitude},{latitude}
      final String startCoords = '${start.longitude},${start.latitude}';
      final String endCoords = '${end.longitude},${end.latitude}';
      
      // We use routing.openstreetmap.de's foot instance for accurate pedestrian paths
      final url = Uri.parse('https://routing.openstreetmap.de/routed-foot/route/v1/driving/$startCoords;$endCoords?overview=full&geometries=geojson');
      
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        
        if (data['code'] == 'Ok' && data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry']; // Expected to be GeoJSON object
          
          if (geometry != null && geometry['coordinates'] != null) {
            List<dynamic> coords = geometry['coordinates'];
            // GeoJSON returns [longitude, latitude] arrays. Convert to LatLngs
            List<LatLng> polylinePoints = coords.where((point) => point is List && point.length >= 2).map((point) {
              return LatLng(point[1].toDouble(), point[0].toDouble());
            }).toList();
            
            return polylinePoints;
          }
        }
      }
      return null;
    } catch (e) {
      print('Error fetching walking route: $e');
      return null;
    }
  }
}
