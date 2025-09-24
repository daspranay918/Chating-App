import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SaveLogic {
  static Future<bool> saveProfile(
    BuildContext context, {
    required String name,
    String? description,
    File? imageFile,
  }) async {
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Name is required")),
      );
      return false;
    }

    // Default description
    if (description == null || description.isEmpty) {
      description = "Hey there! I'm using ChatApp.";
    }

    // Convert image to base64 if provided
    String imageString = "";
    if (imageFile != null) {
      final bytes = await imageFile.readAsBytes();
      imageString = base64Encode(bytes);
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      await FirebaseFirestore.instance.collection("users").doc(user.uid).set({
        "name": name,
        "description": description,
        "profileImage": imageString,
        "email": user.email ?? "",
        "isOnline": true,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile saved successfully")),
      );
      return true;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving profile: $e")),
      );
      return false;
    }
  }
}
