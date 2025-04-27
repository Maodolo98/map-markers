import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart' as loc;
import 'package:map_markers/providers/places_provider.dart' as place_model;
import 'package:provider/provider.dart';
import 'package:geocoding/geocoding.dart';
import '../providers/places_provider.dart';
import '../models/place.dart' as place_model;

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final loc.Location _locationController = loc.Location();
  final Completer<GoogleMapController> _controller = Completer();
  final TextEditingController _searchController = TextEditingController();
  static const LatLng _defaultLocation = LatLng(48.858093, 2.294694); // Tour Eiffel comme emplacement par défaut
  LatLng? _currentPosition;
  final Set<Marker> _markers = {};
  bool _isSearching = false;
  
  // Base de données de lieux prédéfinis pour la simulation
  final Map<String, List<PlaceSuggestion>> _predefinedPlaces = {
    'par': [
      PlaceSuggestion('1', 'Paris, France', 'Paris'),
      PlaceSuggestion('2', 'Parc des Princes, Paris, France', 'Parc des Princes'),
      PlaceSuggestion('3', 'Parc de la Villette, Paris, France', 'Parc de la Villette'),
      PlaceSuggestion('4', 'Parc Monceau, Paris, France', 'Parc Monceau'),
    ],
    'lon': [
      PlaceSuggestion('5', 'Londres, Royaume-Uni', 'Londres'),
      PlaceSuggestion('6', 'Longchamp, Paris, France', 'Longchamp'),
      PlaceSuggestion('7', 'Long Beach, Californie, États-Unis', 'Long Beach'),
      PlaceSuggestion('8', 'Longjumeau, France', 'Longjumeau'),
    ],
    'new': [
      PlaceSuggestion('9', 'New York, NY, États-Unis', 'New York'),
      PlaceSuggestion('10', 'New Delhi, Inde', 'New Delhi'),
      PlaceSuggestion('11', 'New Orleans, LA, États-Unis', 'New Orleans'),
      PlaceSuggestion('12', 'Newcastle, Royaume-Uni', 'Newcastle'),
    ],
    'tok': [
      PlaceSuggestion('13', 'Tokyo, Japon', 'Tokyo'),
      PlaceSuggestion('14', 'Tokushima, Japon', 'Tokushima'),
    ],
    'rom': [
      PlaceSuggestion('15', 'Rome, Italie', 'Rome'),
      PlaceSuggestion('16', 'Romainville, France', 'Romainville'),
      PlaceSuggestion('17', 'Romorantin-Lanthenay, France', 'Romorantin'),
    ],
    'mad': [
      PlaceSuggestion('18', 'Madrid, Espagne', 'Madrid'),
      PlaceSuggestion('19', 'Madeira, Portugal', 'Madeira'),
    ],
    'ber': [
      PlaceSuggestion('20', 'Berlin, Allemagne', 'Berlin'),
      PlaceSuggestion('21', 'Berne, Suisse', 'Berne'),
      PlaceSuggestion('22', 'Berriac, France', 'Berriac'),
    ],
    'las': [
      PlaceSuggestion('23', 'Las Vegas, NV, États-Unis', 'Las Vegas'),
      PlaceSuggestion('24', 'Las Palmas, Espagne', 'Las Palmas'),
    ],
    'syd': [
      PlaceSuggestion('25', 'Sydney, Australie', 'Sydney'),
      PlaceSuggestion('26', 'Sydney, NS, Canada', 'Sydney (Canada)'),
    ],
    'sta': [
      PlaceSuggestion('27', 'Statue de la Liberté, New York, États-Unis', 'Statue de la Liberté'),
      PlaceSuggestion('28', 'Staatsoper, Vienne, Autriche', 'Staatsoper'),
    ],
    'tour': [
      PlaceSuggestion('29', 'Tour Eiffel, Paris, France', 'Tour Eiffel'),
      PlaceSuggestion('30', 'Tour de Pise, Pise, Italie', 'Tour de Pise'),
      PlaceSuggestion('31', 'Tour Montparnasse, Paris, France', 'Tour Montparnasse'),
    ],
    'big': [
      PlaceSuggestion('32', 'Big Ben, Londres, Royaume-Uni', 'Big Ben'),
      PlaceSuggestion('33', 'Big Sur, Californie, États-Unis', 'Big Sur'),
    ],
  };
  
  List<PlaceSuggestion> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _fetchSavedPlaces();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    loc.PermissionStatus permissionGranted;

    serviceEnabled = await _locationController.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _locationController.requestService();
      if (!serviceEnabled) {
        return;
      }
    }

    permissionGranted = await _locationController.hasPermission();
    if (permissionGranted == loc.PermissionStatus.denied) {
      permissionGranted = await _locationController.requestPermission();
      if (permissionGranted != loc.PermissionStatus.granted) {
        return;
      }
    }

    try {
      final locationData = await _locationController.getLocation();
      setState(() {
        _currentPosition = LatLng(
          locationData.latitude!,
          locationData.longitude!,
        );
      });
      _animateToCurrentLocation();
    } catch (e) {
      print("Erreur lors de l'obtention de la localisation: $e");
    }
  }

  Future<void> _fetchSavedPlaces() async {
    await Provider.of<place_model.PlacesProvider>(context, listen: false).fetchAndSetPlaces();
    _updateMarkers();
  }

  void _updateMarkers() {
    setState(() {
      _markers.clear();
      final places = Provider.of<place_model.PlacesProvider>(context, listen: false).places;
      for (var place in places) {
        _markers.add(
          Marker(
            markerId: MarkerId(place.id),
            position: LatLng(place.latitude, place.longitude),
            infoWindow: InfoWindow(
              title: place.title,
              onTap: () {
                _showPlaceDialog(place);
              },
            ),
          ),
        );
      }
    });
  }

  void _addMarkerAtCurrentPosition(LatLng position) async {
    final placeProvider = Provider.of<place_model.PlacesProvider>(context, listen: false);
    
    // Demander le nom du lieu
    final nameController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajouter un lieu favori'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Nom du lieu'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                Navigator.of(ctx).pop(nameController.text);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );

    if (result != null) {
      await placeProvider.addPlace(
        result,
        position.latitude,
        position.longitude,
      );
      _updateMarkers();
    }
  }

  void _showPlaceDialog(place_model.Place place) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(place.title),
        content: Text('Latitude: ${place.latitude}, Longitude: ${place.longitude}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fermer'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Provider.of<place_model.PlacesProvider>(context, listen: false).removePlace(place.id);
              _updateMarkers();
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _animateToCurrentLocation() async {
    if (_currentPosition != null) {
      final GoogleMapController controller = await _controller.future;
      controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: _currentPosition!,
            zoom: 14.0,
          ),
        ),
      );
    }
  }

  // Méthode pour filtrer les suggestions basées sur l'entrée utilisateur
  void _filterSuggestions(String query) {
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
      });
      return;
    }

    final String lowercaseQuery = query.toLowerCase();
    
    // Cherche dans notre base de données prédéfinie
    List<PlaceSuggestion> result = [];
    
    // Chercher des préfixes qui correspondent
    for (var prefix in _predefinedPlaces.keys) {
      if (lowercaseQuery.startsWith(prefix)) {
        result.addAll(_predefinedPlaces[prefix]!);
      }
    }
    
    // Si aucun préfixe ne correspond, chercher des correspondances partielles
    if (result.isEmpty) {
      for (var suggestions in _predefinedPlaces.values) {
        for (var suggestion in suggestions) {
          if (suggestion.mainText.toLowerCase().contains(lowercaseQuery) ||
              suggestion.description.toLowerCase().contains(lowercaseQuery)) {
            result.add(suggestion);
          }
        }
      }
    }
    
    setState(() {
      _suggestions = result;
    });
  }

  Future<void> _selectPlace(PlaceSuggestion suggestion) async {
    setState(() {
      _isSearching = true;
      _searchController.text = suggestion.mainText;
      _suggestions = [];
    });
    
    try {
      List<Location> locations = await locationFromAddress(suggestion.description);
      if (locations.isNotEmpty) {
        final GoogleMapController controller = await _controller.future;
        controller.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(locations.first.latitude, locations.first.longitude),
              zoom: 14.0,
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GOOGLE MAP'),
      ),
      body: Stack(
        children: [
          GoogleMap(
            mapType: MapType.normal,
            initialCameraPosition: const CameraPosition(
              target: _defaultLocation,
              zoom: 14.0,
            ),
            onMapCreated: (GoogleMapController controller) {
              _controller.complete(controller);
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            markers: _markers,
            onLongPress: _addMarkerAtCurrentPosition,
          ),
          // Barre de recherche en haut
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Rechercher des lieux...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _suggestions = [];
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                    ),
                    onChanged: _filterSuggestions,
                  ),
                  // Liste de suggestions
                  if (_suggestions.isNotEmpty)
                    Container(
                      color: Colors.white,
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _suggestions.length,
                        itemBuilder: (context, index) {
                          return ListTile(
                            leading: const Icon(Icons.place),
                            title: Text(_suggestions[index].mainText),
                            subtitle: Text(_suggestions[index].description),
                            onTap: () {
                              _selectPlace(_suggestions[index]);
                            },
                          );
                        },
                      ),
                    ),
                   if (_isSearching)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
          ),
          // Bouton de localisation à gauche
          Positioned(
            left: 16,
            bottom: 16,
            child: FloatingActionButton(
              onPressed: _animateToCurrentLocation,
              backgroundColor: Colors.blue,
              child: const Icon(Icons.my_location, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
// Classe pour stocker les suggestions de lieux
class PlaceSuggestion {
  final String placeId;
  final String description;
  final String mainText;

  PlaceSuggestion(this.placeId, this.description, this.mainText);
}