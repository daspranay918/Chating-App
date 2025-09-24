import 'dart:io';
import 'package:flutter/material.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/profile_image_picker.dart';
import '../logic/save_logic.dart';
import 'chatlist_page.dart';

class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  File? _pickedImage;

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void _onImagePicked(File? image) {
    _pickedImage = image;
  }

  Future<void> _done() async {
    bool success = await SaveLogic.saveProfile(
      context,
      name: nameController.text.trim(),
      description: descriptionController.text.trim(),
      imageFile: _pickedImage,
    );

    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const ChatListPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profile Setup")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ProfileImagePicker(onImagePicked: _onImagePicked),
            const SizedBox(height: 20),
            CustomTextField(
              controller: nameController,
              hintText: "Enter your name",
              prefixIcon: Icons.person,
            ),
            const SizedBox(height: 15),
            CustomTextField(
              controller: descriptionController,
              hintText: "Enter description (optional)",
              prefixIcon: Icons.info_outline,
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _done,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text("Done",
                    style: TextStyle(fontSize: 18, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
