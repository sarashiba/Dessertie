import 'package:flutter/material.dart';
import 'home/home_screen.dart';
import 'profile/profile_screen.dart';
import 'upload/upload_screen.dart';
import 'search/search_screen.dart';
import 'favorite/favorite_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) async {
    if (index == 2) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const UploadScreen()),
      );
      if (result == true) {
        setState(() => _selectedIndex = 0);
      }
      return;
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      const HomeScreen(),
      const SearchScreen(),
      const UploadScreen(),
      
      FavoriteScreen(
        onCariPressed: () {
          setState(() {
            _selectedIndex = 1;
          });
        },
      ),
      
      const ProfileScreen(),
    ];

    return Scaffold(
      body: _selectedIndex == 2 ? pages[0] : pages[_selectedIndex],
      
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        backgroundColor: Colors.white,
        elevation: 3,
        indicatorColor: Colors.pinkAccent.withOpacity(0.2),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: Colors.pinkAccent),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.search, color: Colors.pinkAccent),
            label: 'Cari',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            label: 'Upload',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark, color: Colors.pinkAccent),
            label: 'Favorit',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Colors.pinkAccent),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}