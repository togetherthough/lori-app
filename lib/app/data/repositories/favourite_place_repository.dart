import 'package:lori/app/domain/models/favourite_place.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FavouritePlaceRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<FavouritePlace>> getUserFavouritePlaces() async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('favourite_places')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => FavouritePlace.fromJson(item))
        .toList();
  }

  Future<void> addFavouritePlace(FavouritePlace place) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await _supabase.from('favourite_places').insert({
      'user_id': user.id,
      'name': place.name,
      'address': place.address,
      'location': place.location != null
          ? 'POINT(${place.location!.longitude} ${place.location!.latitude})'
          : null,
    });
  }

  Future<void> deleteFavouritePlace(String id) async {
    await _supabase.from('favourite_places').delete().eq('id', id);
  }
}
