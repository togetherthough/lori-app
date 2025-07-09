import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lori/app/domain/models/favourite_place.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/favourite_place_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

class AddFavouritePlaceScreen extends StatefulWidget {
  const AddFavouritePlaceScreen({super.key});

  @override
  State<AddFavouritePlaceScreen> createState() => _AddFavouritePlaceScreenState();
}

class _AddFavouritePlaceScreenState extends State<AddFavouritePlaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  // Controller and FocusNode for the Autocomplete field
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  LatLng? _selectedLocation;
  String? _selectedAddress;

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _savePlace() {
    if (_formKey.currentState!.validate()) {
      if (_selectedLocation == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a location from the search results.')),
        );
        return;
      }
      
      final provider = Provider.of<FavouritePlaceProvider>(context, listen: false);
      final newPlace = FavouritePlace(
        id: const Uuid().v4(),
        userId: '', // Will be set by the repository
        name: _nameController.text,
        address: _selectedAddress,
        location: _selectedLocation,
        createdAt: DateTime.now(),
      );
      provider.addFavouritePlace(newPlace);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Favourite Place'),
        backgroundColor: AppColors.primary,
      ),
      body: GestureDetector(
        onTap: () {
          // Dismiss keyboard when tapping outside of the text fields.
          FocusScope.of(context).unfocus();
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                RawAutocomplete<Map<String, dynamic>>(
                  textEditingController: _searchController,
                  focusNode: _searchFocusNode,
                  displayStringForOption: (option) => option['description'] ?? '',
                  optionsBuilder: (TextEditingValue textEditingValue) async {
                    if (textEditingValue.text.isEmpty) {
                      Provider.of<LocationProvider>(context, listen: false).clearSearch();
                      return const Iterable<Map<String, dynamic>>.empty();
                    }
                    final provider = Provider.of<LocationProvider>(context, listen: false);
                    await provider.searchPlace(textEditingValue.text);
                    return provider.searchResults;
                  },
                  onSelected: (Map<String, dynamic> selection) async {
                    final provider = Provider.of<LocationProvider>(context, listen: false);
                    final placeId = selection['place_id'] as String?;
                    if (placeId == null) return;

                    final details = await provider.getPlaceDetails(placeId);
                    if (details != null && mounted) {
                      setState(() {
                        _selectedLocation = details['location'];
                        _selectedAddress = details['address'];
                        _searchController.text = _selectedAddress ?? 'Unknown Location';
                      });
                    }
                    _searchFocusNode.unfocus();
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(labelText: 'Search for a location'),
                    );
                  },
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        child: SizedBox(
                          height: 200.0,
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final option = options.elementAt(index);
                              return ListTile(
                                title: Text(option['description'] ?? ''),
                                onTap: () {
                                  onSelected(option);
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _savePlace,
                  child: const Text('Save Place'),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
