import 'package:flutter/material.dart';
import 'package:lori/app/data/repositories/favourite_place_repository.dart';
import 'package:lori/app/domain/models/favourite_place.dart';

class FavouritePlaceProvider extends ChangeNotifier {
  final FavouritePlaceRepository _repository;
  List<FavouritePlace> _favouritePlaces = [];
  bool _isLoading = false;

  FavouritePlaceProvider(this._repository);

  List<FavouritePlace> get favouritePlaces => _favouritePlaces;
  bool get isLoading => _isLoading;

  Future<void> loadFavouritePlaces() async {
    _isLoading = true;
    notifyListeners();
    try {
      _favouritePlaces = await _repository.getUserFavouritePlaces();
    } catch (e) {
      // Handle error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addFavouritePlace(FavouritePlace place) async {
    try {
      await _repository.addFavouritePlace(place);
      await loadFavouritePlaces(); // Refresh the list
    } catch (e) {
      // Handle error
    }
  }

  Future<void> deleteFavouritePlace(String id) async {
    try {
      await _repository.deleteFavouritePlace(id);
      _favouritePlaces.removeWhere((place) => place.id == id);
      notifyListeners();
    } catch (e) {
      // Handle error
    }
  }
}
