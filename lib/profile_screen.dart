import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends StatefulWidget {
  final String uid;
  const ProfileScreen({required this.uid, super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  String? _profileUrl;
  bool _loading = false;

  bool _isEditingName = false;
  bool _nameChanged = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _nameController.addListener(() {
      final changed = _nameController.text.trim() != (_profileUrl == null ? '' : _nameController.text.trim());
      if (mounted) {
        setState(() {
          _nameChanged = true; // Enable save if user edits text
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
    if (doc.exists) {
      final data = doc.data()!;
      _nameController.text = data['username'] ?? '';
      setState(() => _profileUrl = data['profilePic']);
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Select Image Source'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ImageSource.camera),
            child: const Text('Camera'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ImageSource.gallery),
            child: const Text('Gallery'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (source == null) return;

    final pickedFile = await picker.pickImage(source: source, imageQuality: 70);
    if (pickedFile == null) return;

    setState(() => _loading = true);
    try {
      final ref = FirebaseStorage.instance.ref().child('profile_pics/${widget.uid}.jpg');
      await ref.putFile(File(pickedFile.path));
      final url = await ref.getDownloadURL();
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).update({'profilePic': url});
      setState(() => _profileUrl = url);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to upload image: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _deleteProfilePicture() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Profile Picture'),
        content: const Text('Are you sure you want to delete the picture?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _loading = true);
    try {
      // Delete from storage
      final ref = FirebaseStorage.instance.ref().child('profile_pics/${widget.uid}.jpg');
      await ref.delete();

      // Remove from Firestore
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).update({'profilePic': FieldValue.delete()});

      setState(() => _profileUrl = null);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to delete picture: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveName() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).update({
        'username': _nameController.text.trim(),
      });
      setState(() {
        _isEditingName = false;
        _nameChanged = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save name: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileImage = _profileUrl != null
        ? CircleAvatar(
      radius: 54,
      backgroundImage: NetworkImage(_profileUrl!),
      backgroundColor: Colors.transparent,
    )
        : CircleAvatar(
      radius: 54,
      backgroundColor: Colors.transparent,
      child: Icon(Icons.person, size: 72, color: Colors.grey.shade700),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              children: [
                const SizedBox(height: 8),

                // Profile picture + edit/delete buttons
                Stack(
                  alignment: Alignment.center,
                  children: [
                    profileImage,
                    if (_loading)
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(54),
                        ),
                        child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.black),
                      tooltip: 'Edit Profile Picture',
                      onPressed: _loading ? null : _pickAndUploadImage,
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.redAccent),
                      tooltip: 'Delete Profile Picture',
                      onPressed: _loading || _profileUrl == null ? null : _deleteProfilePicture,
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Username display or editing
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!_isEditingName)
                      Expanded(
                        child: Text(
                          _nameController.text.trim().isEmpty ? 'No display name set' : _nameController.text.trim(),
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (!_isEditingName)
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.black),
                        tooltip: 'Edit Display Name',
                        onPressed: () {
                          setState(() {
                            _isEditingName = true;
                            _nameChanged = false;
                          });
                        },
                      ),
                    if (_isEditingName)
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          autofocus: true,
                          decoration: const InputDecoration(
                            labelText: 'Display name',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _nameChanged = value.trim().isNotEmpty;
                            });
                          },
                        ),
                      ),
                  ],
                ),

                if (_isEditingName) const SizedBox(height: 16),

                if (_isEditingName)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _nameChanged && !_loading ? _saveName : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                      child: _loading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                        'Save',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
