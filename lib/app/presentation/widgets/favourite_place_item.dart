import 'package:flutter/material.dart';
import 'package:lori/app/domain/models/favourite_place.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';

class FavouritePlaceItem extends StatelessWidget {
  final FavouritePlace place;
  final VoidCallback onDelete;

  const FavouritePlaceItem({super.key, required this.place, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.star_border, color: AppColors.mainText),
      title: Text(place.name, style: const TextStyle(color: AppColors.mainText)),
      subtitle: place.address != null
          ? Text(place.address!, style: const TextStyle(color: AppColors.secondaryText))
          : null,
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, color: AppColors.emergency),
        onPressed: onDelete,
      ),
    );
  }
}
