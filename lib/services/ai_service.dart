import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/tour_stop.dart';

class AIService {
  Future<List<TourStop>> generateTour(double latitude, double longitude) async {
    final isDemoMode = dotenv.env['DEMO_MODE'] == 'true';

    if (isDemoMode) {
      // Simulate network request
      await Future.delayed(Duration(seconds: 2));
      return _getDemoStops();
    }

    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || apiKey == 'your_gemini_api_key_here') {
      throw Exception('Gemini API key is missing. Please add it to your .env file.');
    }

    final model = GenerativeModel(
      model: 'gemini-3.1-flash-lite-preview',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
      )
    );

    final prompt = '''
You are a local virtual tour guide. The user is at or wants a walking tour near the coordinates (Latitude: $latitude, Longitude: $longitude).
Please provide a list of exactly 5 interesting and popular attractions forming an optimized walking tour (close to each other).
For the description, provide a highly detailed, immersive 3-4 paragraph explanation. Include fascinating history, fun facts, and explicitly mention detailed features of what to look out for so the user doesn't miss anything while there.
Return specifically in this JSON array format (do NOT include markdown code blocks, just raw JSON array text):
[
  {
    "name": "Attraction Name",
    "latitude": 0.000,
    "longitude": 0.000,
    "description": "A very interesting fact or short description about this place that a tour guide would tell you."
  }
]
''';

    final content = [Content.text(prompt)];
    final response = await model.generateContent(content);

    if (response.text == null) {
      throw Exception('AI returned empty response.');
    }

    // Attempt to sanitize any accidental markdown
    String jsonString = response.text!.trim();
    if (jsonString.startsWith('```json')) {
      jsonString = jsonString.substring(7);
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
    } else if (jsonString.startsWith('```')) {
      jsonString = jsonString.substring(3);
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
    }

    final List<dynamic> decodedJson = jsonDecode(jsonString.trim());
    return decodedJson.map((json) => TourStop.fromJson(json)).toList();
  }

  List<TourStop> _getDemoStops() {
    return [
      TourStop(
        name: "Central Park Bethesda Terrace",
        latitude: 40.7738,
        longitude: -73.9708,
        description: "Considered the heart of Central Park, Bethesda Terrace features a magnificent fountain and the famous Bethesda Arcade. The arcade is renowned for its Minton tile ceiling, the only one of its kind in the world. \n\nOriginally designed by Calvert Vaux and Jacob Wrey Mould, construction was completed in 1863. It was one of the very first structures built within the park and continues to be one of the most recognizable filming locations in New York City.\n\nWhile you are here, be sure to look closely at the intricate carvings on the sandstone pillars depicting the seasons, and try out the incredible acoustics beneath the arcade where street musicians frequently perform.",
      ),
      TourStop(
        name: "The Metropolitan Museum of Art",
        latitude: 40.7794,
        longitude: -73.9632,
        description: "The 'Met' is the largest art museum in the Americas and features over two million works, divided among 17 curatorial departments. The main building on Fifth Avenue is a masterpiece of Beaux-Arts architecture.\n\nFounded in 1870, this cultural monolith houses everything from classic antiquity and ancient Egypt to paintings from nearly all the European masters, and an extensive collection of American and modern art.\n\nKeep an eye out for the Temple of Dendur, a complete ancient Egyptian temple reconstructed within a massive glass atrium. Don't forget to visit the rooftop garden for unparalleled panoramic views of the entire park!",
      ),
      TourStop(
        name: "Belvedere Castle",
        latitude: 40.7796,
        longitude: -73.9691,
        description: "Perched high on Vista Rock, Belvedere Castle is a miniature folly serving as both a stunning aesthetic landmark and a functional weather station for New York City since 1919.\n\nDesigned primarily for its sweeping views, the castle features a mix of Gothic and Romanesque architectural styles. The word 'Belvedere' rightfully translates to 'beautiful view' in Italian.\n\nMake your way up the narrow, winding spiral staircases to the observation decks. Take particular notice of the bronze wind anemometers spinning on the towers, and look out over Turtle Pond directly below to spot local wildlife.",
      ),
      TourStop(
        name: "American Museum of Natural History",
        latitude: 40.7813,
        longitude: -73.9740,
        description: "Situated just across the street from Central Park, the AMNH is a colossal complex comprising 28 interconnected buildings housing 45 permanent exhibition halls. It is a world-class center for scientific research and education.\n\nSince its opening in 1869, the museum has amassed a collection of over 34 million specimens of plants, animals, fossils, and minerals. It is famously home to the spectacular Rose Center for Earth and Space.\n\nWhile browsing the iconic dinosaur halls, look for the towering Barosaurus skeleton rearing up to protect its young in the main rotunda. Also, don't miss the enormous, 94-foot-long blue whale model suspended from the ceiling in the Milstein Hall of Ocean Life.",
      ),
      TourStop(
        name: "Strawberry Fields",
        latitude: 40.7756,
        longitude: -73.9750,
        description: "Strawberry Fields is a 2.5-acre landscaped section in Central Park that is dedicated to the memory of former Beatles member John Lennon. It gets its namesake from the famous Beatles track 'Strawberry Fields Forever'.\n\nThe area was officially dedicated on October 9, 1985, which would have been Lennon's 45th birthday, by his widow Yoko Ono and then-mayor Ed Koch. It offers an intentionally quiet zone within the bustling city.\n\nThe centerpiece to look out for is the iconic 'Imagine' mosaic. It was actually a gift from the city of Naples, Italy. Notice the distinct landscaping features surrounding it, as Yoko Ono specifically requested 161 species of plants to represent all the countries in the world at that time.",
      ),
    ];
  }
}
