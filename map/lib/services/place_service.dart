// lib/services/place_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class PlaceService {
  static const String _apiKey = "VOTRE_CLÉ_API"; // Remplacez par votre clé API
  
  static Future<List<Suggestion>> getSuggestions(String input) async {
    // L'API de prédiction de lieux de Google
    final String url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$input&types=geocode&language=fr&key=$_apiKey';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final result = json.decode(response.body);
      if (result['status'] == 'OK') {
        return result['predictions']
            .map<Suggestion>((p) => Suggestion(
                  p['place_id'],
                  p['description'],
                  p['structured_formatting']['main_text'],
                ))
            .toList();
      }
      return [];
    } else {
      throw Exception('Échec de chargement des suggestions');
    }
  }

  static Future<Place> getPlaceDetails(String placeId) async {
    // L'API de détails de lieu de Google
    final String url =
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&fields=geometry&key=$_apiKey';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final result = json.decode(response.body);
      if (result['status'] == 'OK') {
        final location = result['result']['geometry']['location'];
        return Place(
          latitude: location['lat'],
          longitude: location['lng'],
        );
      }
      throw Exception('Lieu non trouvé');
    } else {
      throw Exception('Échec de chargement des détails');
    }
  }
}

class Suggestion {
  final String placeId;
  final String description;
  final String mainText;

  Suggestion(this.placeId, this.description, this.mainText);
}

class Place {
  final double latitude;
  final double longitude;

  Place({required this.latitude, required this.longitude});
}