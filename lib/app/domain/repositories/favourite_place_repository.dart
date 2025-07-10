import 'package:lori/app/domain/models/favourite_place.dart';

abstract class FavouritePlaceRepository {
  Future<List<FavouritePlace>> getFavouritePlaces();
  Future<void> addFavouritePlace(FavouritePlace place);
  Future<void> deleteFavouritePlace(String id);
}
