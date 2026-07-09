import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import '../../widgets/common_widgets.dart';
import '../../core/repository/media_repository.dart';
import 'package:intl/intl.dart';

class SuggestEventScreen extends StatefulWidget {
  const SuggestEventScreen({super.key});

  @override
  State<SuggestEventScreen> createState() => _SuggestEventScreenState();
}

class _SuggestEventScreenState extends State<SuggestEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final typeController = TextEditingController();
  final purposeController = TextEditingController();
  final attendeesController = TextEditingController();
  final specialGuestsController = TextEditingController();
  final menuController = TextEditingController();
  final additionalRequirementsController = TextEditingController();
  String? selectedPackage;
  DateTime? selectedDate;
  File? selectedImage;
  bool isLoading = false;
  final MediaRepository _mediaRepository = MediaRepository();
  final ImagePicker _picker = ImagePicker();

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2026),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(primary: Colors.deepPurpleAccent),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<void> _pickImage() async {
    PermissionStatus status;
    if (Platform.isAndroid) {
      bool isAndroid13OrHigher = defaultTargetPlatform == TargetPlatform.android &&
          (await _getAndroidSdkVersion() >= 33);
      status = isAndroid13OrHigher
          ? await Permission.photos.request()
          : await Permission.storage.request();
    } else {
      status = await Permission.photos.request();
    }

    if (status.isGranted) {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          selectedImage = File(image.path);
        });
      }
    } else if (status.isPermanentlyDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable storage/photos permission in settings')),
      );
      await openAppSettings();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Storage/photos permission denied')),
      );
    }
  }

  Future<int> _getAndroidSdkVersion() async {
    if (Platform.isAndroid) {
      return 33; // Assume Android 13 for simplicity; adjust based on device if needed
    }
    return 0;
  }

  Future<void> _submitEvent() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a date')),
      );
      return;
    }
    if (selectedPackage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a package')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to submit an event')),
        );
        return;
      }

      String? imageUrl;
      if (selectedImage != null) {
        imageUrl = await _mediaRepository.uploadImage(selectedImage!);
      }

      await FirebaseFirestore.instance.collection('event_suggestions').add({
        'title': titleController.text.trim(),
        'type': typeController.text.trim(),
        'purpose': purposeController.text.trim(),
        'attendees': int.tryParse(attendeesController.text.trim()) ?? 0,
        'specialGuests': specialGuestsController.text.trim(),
        'package': selectedPackage,
        'menu': menuController.text.trim(),
        'date': DateFormat('yyyy-MM-dd').format(selectedDate!),
        'additionalRequirements': additionalRequirementsController.text.trim(),
        'imageUrl': imageUrl,
        'status': 'pending',
        'createdBy': user.uid,
        'createdAt': Timestamp.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event submitted successfully!')),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit event: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    typeController.dispose();
    purposeController.dispose();
    attendeesController.dispose();
    specialGuestsController.dispose();
    menuController.dispose();
    additionalRequirementsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suggest an Event'),
        backgroundColor: Colors.deepPurpleAccent,
      ),
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create New Event',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: titleController,
                  labelText: 'Event Title',
                  icon: Icons.event,
                  validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Please enter an event title' : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: typeController,
                  labelText: 'Event Type (e.g., Wedding, Corporate)',
                  icon: Icons.category,
                  validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Please enter an event type' : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: purposeController,
                  labelText: 'Purpose',
                  icon: Icons.info,
                  validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Please enter the event purpose' : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: attendeesController,
                  labelText: 'Number of Attendees',
                  keyboardType: TextInputType.number,
                  icon: Icons.group,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the number of attendees';
                    }
                    if (int.tryParse(value) == null || int.parse(value) <= 0) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: specialGuestsController,
                  labelText: 'Special Guests (Optional)',
                  icon: Icons.star,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedPackage,
                  decoration: const InputDecoration(
                    labelText: 'Package',
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.deepPurpleAccent),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.deepPurpleAccent, width: 2),
                    ),
                  ),
                  dropdownColor: Colors.deepPurple.shade900,
                  style: const TextStyle(color: Colors.white),
                  items: ['Basic', 'Premium', 'Custom'].map((String package) {
                    return DropdownMenuItem<String>(
                      value: package,
                      child: Text(package),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedPackage = value);
                  },
                  validator: (value) => value == null ? 'Please select a package' : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: menuController,
                  labelText: 'Menu Items (e.g., Pizza, Salad)',
                  icon: Icons.restaurant,
                  validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Please enter menu items' : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: additionalRequirementsController,
                  labelText: 'Additional Requirements (Optional)',
                  icon: Icons.note,
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => _selectDate(context),
                  child: AbsorbPointer(
                    child: CustomTextField(
                      controller: TextEditingController(
                        text: selectedDate != null ? DateFormat('yyyy-MM-dd').format(selectedDate!) : '',
                      ),
                      labelText: 'Date',
                      icon: Icons.calendar_today,
                      validator: (value) =>
                      selectedDate == null ? 'Please select a date' : null,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.deepPurpleAccent),
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.deepPurple.shade900,
                    ),
                    child: selectedImage != null
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(selectedImage!, fit: BoxFit.cover),
                    )
                        : const Center(
                      child: Text(
                        'Tap to select an event image',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  text: 'Submit Event',
                  onPressed: _submitEvent,
                  isLoading: isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}