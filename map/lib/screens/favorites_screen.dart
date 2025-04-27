import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/places_provider.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorite Places'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              // Cette fonctionnalité est gérée dans l'écran de carte
            },
          ),
        ],
      ),
      body: FutureBuilder(
        future: Provider.of<PlacesProvider>(context, listen: false).fetchAndSetPlaces(),
        builder: (ctx, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return Consumer<PlacesProvider>(
            builder: (ctx, placesData, child) {
              if (placesData.places.isEmpty) {
                return const Center(
                  child: Text('Aucun lieu favori ajouté.'),
                );
              }
              return ListView.builder(
                itemCount: placesData.places.length,
                itemBuilder: (ctx, i) => Dismissible(
                  key: ValueKey(placesData.places[i].id),
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 4,
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (direction) {
                    return showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Êtes-vous sûr?'),
                        content: const Text(
                          'Voulez-vous supprimer ce lieu de vos favoris?',
                        ),
                        actions: <Widget>[
                          TextButton(
                            child: const Text('Non'),
                            onPressed: () {
                              Navigator.of(ctx).pop(false);
                            },
                          ),
                          TextButton(
                            child: const Text('Oui'),
                            onPressed: () {
                              Navigator.of(ctx).pop(true);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                  onDismissed: (direction) {
                    Provider.of<PlacesProvider>(context, listen: false)
                        .removePlace(placesData.places[i].id);
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 4,
                    ),
                    child: ListTile(
                      title: Text(placesData.places[i].title),
                      subtitle: Text(
                        'Lat: ${placesData.places[i].latitude.toStringAsFixed(4)}, Lng: ${placesData.places[i].longitude.toStringAsFixed(4)}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () {
                          Provider.of<PlacesProvider>(context, listen: false)
                              .removePlace(placesData.places[i].id);
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}