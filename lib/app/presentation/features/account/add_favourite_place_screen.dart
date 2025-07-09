import 'package:flutter/material.dart';
import 'package:lori/app/domain/models/favourite_place.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/favourite_place_provider.dart';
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
  final _addressController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Favourite Place'),
        backgroundColor: AppColors.primary,
      ),
      body: Padding(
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
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Address (Optional)'),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    final provider = Provider.of<FavouritePlaceProvider>(context, listen: false);
                    final newPlace = FavouritePlace(
                      id: const Uuid().v4(), // Placeholder, DB will generate
                      userId: '', // Placeholder, repo will set
                      name: _nameController.text,
                      address: _addressController.text.isNotEmpty ? _addressController.text : null,
                      createdAt: DateTime.now(),
                    );
                    provider.addFavouritePlace(newPlace);
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('Save Place'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
