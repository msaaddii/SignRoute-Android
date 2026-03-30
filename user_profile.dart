import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  static const Color brandYellow = Color(0xFFFFD400);

  final User? currentUser = FirebaseAuth.instance.currentUser;

  // User data
  String userName = 'Loading...';
  String userEmail = 'Loading...';
  String memberSince = 'Loading...';
  String selectedLanguage = 'English';
  bool accessibilityMode = true;
  bool notificationsOn = false;
  String selectedTheme = 'Light';
  String selectedVoiceType = 'Default';

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Load user data from Firebase
  Future<void> _loadUserData() async {
    if (currentUser == null) {
      setState(() {
        isLoading = false;
        userName = 'Guest User';
        userEmail = 'Not logged in';
      });
      return;
    }

    try {
      // Get user email and creation date from Firebase Auth
      setState(() {
        userEmail = currentUser!.email ?? 'No email';

        // Format member since date
        if (currentUser!.metadata.creationTime != null) {
          memberSince = DateFormat('MMMM yyyy').format(currentUser!.metadata.creationTime!);
        }
      });

      // Get additional user data from Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data();
        setState(() {
          userName = data?['name'] ?? data?['displayName'] ?? 'User';
          selectedLanguage = data?['language'] ?? 'English';
          accessibilityMode = data?['accessibilityMode'] ?? true;
          notificationsOn = data?['notificationsEnabled'] ?? false;
          selectedTheme = data?['theme'] ?? 'Light';
          selectedVoiceType = data?['voiceType'] ?? 'Default';
          isLoading = false;
        });
      } else {
        // Create user document if it doesn't exist
        await _createUserDocument();
      }
    } catch (e) {
      print('Error loading user data: $e');
      setState(() {
        isLoading = false;
        userName = currentUser?.displayName ?? 'User';
      });
    }
  }

  // Create initial user document
  Future<void> _createUserDocument() async {
    if (currentUser == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .set({
        'name': currentUser!.displayName ?? 'User',
        'email': currentUser!.email,
        'language': 'English',
        'accessibilityMode': true,
        'notificationsEnabled': false,
        'theme': 'Light',
        'voiceType': 'Default',
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        userName = currentUser!.displayName ?? 'User';
        isLoading = false;
      });
    } catch (e) {
      print('Error creating user document: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  // Update user data in Firestore
  Future<void> _updateUserData(Map<String, dynamic> updates) async {
    if (currentUser == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .update(updates);
    } catch (e) {
      print('Error updating user data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update: $e')),
      );
    }
  }

  // Edit name dialog
  Future<void> _editName() async {
    final TextEditingController nameController = TextEditingController(text: userName);

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Name'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(
              hintText: 'Enter your name',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: brandYellow),
              onPressed: () => Navigator.pop(context, nameController.text),
              child: const Text('Save', style: TextStyle(color: Colors.black)),
            ),
          ],
        );
      },
    );

    if (result != null && result.isNotEmpty && result != userName) {
      await _updateUserData({'name': result});
      setState(() {
        userName = result;
      });
    }
  }

  // Select language dialog
  Future<void> _selectLanguage() async {
    final languages = ['English', 'Urdu'];

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Select Language'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: languages.map((lang) {
              return RadioListTile<String>(
                title: Text(lang),
                value: lang,
                groupValue: selectedLanguage,
                activeColor: brandYellow,
                onChanged: (value) => Navigator.pop(context, value),
              );
            }).toList(),
          ),
        );
      },
    );

    if (result != null) {
      await _updateUserData({'language': result});
      setState(() {
        selectedLanguage = result;
      });
    }
  }

  // Select theme dialog
  Future<void> _selectTheme() async {
    final themes = ['Light', 'Dark'];

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Select Theme'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: themes.map((theme) {
              return RadioListTile<String>(
                title: Text(theme),
                value: theme,
                groupValue: selectedTheme,
                activeColor: brandYellow,
                onChanged: (value) => Navigator.pop(context, value),
              );
            }).toList(),
          ),
        );
      },
    );

    if (result != null) {
      await _updateUserData({'theme': result});
      setState(() {
        selectedTheme = result;
      });
    }
  }

  // Select voice type dialog
  Future<void> _selectVoiceType() async {
    final voices = ['Default', 'Male', 'Female'];

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Select Voice Type'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: voices.map((voice) {
              return RadioListTile<String>(
                title: Text(voice),
                value: voice,
                groupValue: selectedVoiceType,
                activeColor: brandYellow,
                onChanged: (value) => Navigator.pop(context, value),
              );
            }).toList(),
          ),
        );
      },
    );

    if (result != null) {
      await _updateUserData({'voiceType': result});
      setState(() {
        selectedVoiceType = result;
      });
    }
  }

  // Logout
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Logout', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  // ---------------- TOP BAR ----------------
  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 12, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'User Profile',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.black87),
            onPressed: _logout,
          ),
        ],
      ),
    );
  }

  // ---------------- STRAIGHT YELLOW HEADER ----------------
  Widget _headerBox() {
    return Container(
      height: 90,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      color: brandYellow,
      child: SafeArea(child: _topBar()),
    );
  }

  // ---------------- STATIC PROFILE PICTURE SECTION (NO UPLOAD) ----------------
  Widget _avatarSection() {
    return Transform.translate(
      offset: const Offset(0, -1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(
          children: [
            // Static Profile Picture (no edit button)
            Container(
              width: 115,
              height: 115,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: brandYellow, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 6),
                  )
                ],
                color: Colors.grey.shade200,
              ),
              child: ClipOval(
                child: Icon(
                  Icons.person,
                  size: 60,
                  color: Colors.grey.shade600,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // USER NAME with Edit
            GestureDetector(
              onTap: _editName,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isLoading ? 'Loading...' : userName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.edit, size: 18, color: Colors.black54),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // SUBTEXT + HAND ICON
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Connecting through signs',
                  style: TextStyle(color: Colors.black54),
                ),
                SizedBox(width: 6),
                Icon(Icons.front_hand_rounded,
                    size: 20, color: Colors.black54),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- INFO ROW ----------------
  Widget _infoRow(IconData icon, String label, String value,
      {VoidCallback? onTap, Widget? trailing}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        child: Row(
          children: [
            Icon(icon, color: Colors.black54),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.chevron_right, color: Colors.black38),
          ],
        ),
      ),
    );
  }

  // ---------------- PERSONAL DETAILS CARD ----------------
  Widget _personalDetailsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              'Personal Details',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          const Divider(),

          _infoRow(Icons.email_outlined, 'Email', isLoading ? 'Loading...' : userEmail),
          _infoRow(
            Icons.language,
            'Language',
            isLoading ? 'Loading...' : selectedLanguage,
            onTap: _selectLanguage,
          ),
          _infoRow(
            Icons.calendar_today_outlined,
            'Member since',
            isLoading ? 'Loading...' : memberSince,
          ),

          // Accessibility toggle
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            child: Row(
              children: [
                const Icon(Icons.accessibility_new, color: Colors.black54),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Accessibility Mode',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Switch(
                  value: accessibilityMode,
                  activeColor: brandYellow,
                  onChanged: (v) {
                    setState(() => accessibilityMode = v);
                    _updateUserData({'accessibilityMode': v});
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- PREFERENCES CARD ----------------
  Widget _preferencesCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Preferences',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
          const Divider(),

          // Notification Toggle
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Row(
              children: [
                const Icon(Icons.notifications_none, color: Colors.black54),
                const SizedBox(width: 12),
                const Expanded(
                    child: Text('Notification',
                        style: TextStyle(fontWeight: FontWeight.w700))),
                Switch(
                  value: notificationsOn,
                  activeColor: brandYellow,
                  onChanged: (v) {
                    setState(() => notificationsOn = v);
                    _updateUserData({'notificationsEnabled': v});
                  },
                ),
              ],
            ),
          ),

          // Voice
          InkWell(
            onTap: _selectVoiceType,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Row(
                children: [
                  const Icon(Icons.volume_up_outlined, color: Colors.black54),
                  const SizedBox(width: 12),
                  const Expanded(
                      child: Text('Voice Type',
                          style: TextStyle(fontWeight: FontWeight.w700))),
                  Text(selectedVoiceType, style: const TextStyle(color: Colors.black54)),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, color: Colors.black38),
                ],
              ),
            ),
          ),

          // Theme
          InkWell(
            onTap: _selectTheme,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Row(
                children: [
                  const Icon(Icons.palette_outlined, color: Colors.black54),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Theme',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Text(selectedTheme, style: const TextStyle(color: Colors.black54)),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, color: Colors.black38),
                ],
              ),
            ),
          ),

          // Language
          InkWell(
            onTap: _selectLanguage,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Row(
                children: [
                  const Icon(Icons.language, color: Colors.black54),
                  const SizedBox(width: 12),
                  const Expanded(
                      child: Text('App Language',
                          style: TextStyle(fontWeight: FontWeight.w700))),
                  Text(selectedLanguage, style: const TextStyle(color: Colors.black54)),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, color: Colors.black38),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- BUILD UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _headerBox(),
          Expanded(
            child: isLoading
                ? const Center(
              child: CircularProgressIndicator(color: brandYellow),
            )
                : SingleChildScrollView(
              child: Column(
                children: [
                  _avatarSection(),
                  _personalDetailsCard(),
                  _preferencesCard(),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}