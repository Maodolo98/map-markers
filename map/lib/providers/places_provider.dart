import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/place.dart';

class PlacesProvider with ChangeNotifier {
  List<Place> _places = [];

  List<Place> get places {
    return [..._places];
  }

  Future<void> fetchAndSetPlaces() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('places')) {
      return;
    }
    final placesData = json.decode(prefs.getString('places')!) as List<dynamic>;
    _places = placesData
        .map((item) => Place.fromMap(item as Map<String, dynamic>))
        .toList();
    notifyListeners();
  }

  Future<void> addPlace(String title, double latitude, double longitude) async {
    final newPlace = Place(
      id: DateTime.now().toString(),
      title: title,
      latitude: latitude,
      longitude: longitude,
    );
    _places.add(newPlace);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final placesData = json.encode(
      _places.map((place) => place.toMap()).toList(),
    );
    prefs.setString('places', placesData);
  }

  Future<void> removePlace(String id) async {
    _places.removeWhere((place) => place.id == id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final placesData = json.encode(
      _places.map((place) => place.toMap()).toList(),
    );
    prefs.setString('places', placesData);
  }

  Place findById(String id) {
    return _places.firstWhere((place) => place.id == id);
  }
}