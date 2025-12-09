import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/bottom_nav_bar.dart';
import 'donate_screen_new.dart';
import 'track_donation_screen.dart';
import 'impact_screen.dart';
import '../core/providers/auth_provider.dart';
import '../core/constants/enums.dart';
import '../auth/sign_up_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _activeIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final userName = authProvider.user?.name ?? 'Guest';
        final userRole = authProvider.user?.role ?? UserRole.donorIndividual;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: const Text('DRA-UG'),
            backgroundColor: const Color(0xFF4DB8AC),
            elevation: 0,
            actions: [
              Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
              ),
            ],
          ),
          endDrawer: Drawer(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: const BoxDecoration(
                    color: Color(0xFF4DB8AC),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        authProvider.user?.email ?? '',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.email),
                  title: const Text('Email us for help'),
                  onTap: () async {
                    Navigator.pop(context); // Close drawer
                    final Uri emailUri = Uri(
                      scheme: 'mailto',
                      path: 'francis.b.kaz@gmail.com',
                      query: Uri.encodeFull(
                        'subject=Help Request - DRA App&body=Hello,\n\nI need help with:\n\n[Describe your issue here]\n\nThank you!'
                      ),
                    );
                    
                    if (await canLaunchUrl(emailUri)) {
                      await launchUrl(emailUri);
                    } else {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not open email app. Please email: francis.b.kaz@gmail.com'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    Navigator.pop(context); // Close drawer
                    await authProvider.logout();
                    if (mounted) {
                      Navigator.pushReplacementNamed(context, '/sign-up');
                    }
                  },
                ),
              ],
            ),
          ),
          body: IndexedStack(
            index: _activeIndex,
            children: [
              _buildHomeContent(userName, userRole),
              const DonateScreen(),
              const TrackDonationScreen(),
              const ImpactScreen(),
            ],
          ),
          bottomNavigationBar: BottomNavBar(
            activeIndex: _activeIndex,
            onTap: (i) => setState(() => _activeIndex = i),
          ),
        );
      },
    );
  }

  Widget _buildHomeContent(String userName, UserRole userRole) {
    return Column(
      children: [
        // Header Section with gradient and background pattern
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF4DB8AC),
                Color(0xFF5EBDB2),
              ],
            ),
          ),
          child: Stack(
            children: [
              // Background pattern/image
              Positioned.fill(
                child: Opacity(
                  opacity: 0.1,
                  child: Image.network(
                    'https://images.unsplash.com/photo-1488459716781-31db52582fe9?w=800',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(
                          image: DecorationImage(
                            image: NetworkImage(
                              'https://www.transparenttextures.com/patterns/cubes.png',
                            ),
                            fit: BoxFit.cover,
                            repeat: ImageRepeat.repeat,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Content
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back $userName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Let's catch you up with everything today",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Stats Row with highlight effect
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Meals Saved Today',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    '2,847',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Communities Reached',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    '51',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Main Content
        Expanded(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick Actions
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D3142),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _activeIndex = 1),
                          child: _buildActionButton(
                            icon: Icons.inventory_2_outlined,
                            label: 'Donate food',
                            color: const Color(0xFFB4D766),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (userRole == UserRole.receiver)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _activeIndex = 2),
                            child: _buildActionButton(
                              icon: Icons.download_outlined,
                              label: 'Request Food',
                              color: const Color(0xFFC5E370),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  // Recent Donations
                  const Text(
                    'Recent Donations',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D3142),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Below are the organizations that have fed a hand today',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF8E8E93),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Donation Cards
                  _buildDonationCard(
                    image: 'vegetables',
                    title: 'Makerere Market',
                    time: '15 mins ago',
                    description: 'Donated Fresh vegetables and fruits.',
                    location: 'wandegeya, Kampala',
                    imageOnRight: false,
                  ),
                  const SizedBox(height: 16),
                  _buildDonationCard(
                    image: 'restaurant',
                    title: 'Java House Acacia',
                    time: '2hr ago',
                    description: 'Donated portions of prepared meals.',
                    location: 'wandegeya, Kampala',
                    imageOnRight: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 32,
            color: Colors.white,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonationCard({
    required String image,
    required String title,
    required String time,
    required String description,
    required String location,
    required bool imageOnRight,
  }) {
    final imageWidget = Container(
      width: 100,
      height: 90,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(12),
        image: DecorationImage(
          image: image == 'vegetables'
              ? const NetworkImage(
                  'https://images.unsplash.com/photo-1610348725531-843dff563e2c?w=400')
              : const NetworkImage(
                  'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400'),
          fit: BoxFit.cover,
        ),
      ),
    );

    final contentWidget = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE74C3C),
                  ),
                ),
              ),
              const Icon(
                Icons.favorite_border,
                size: 20,
                color: Color(0xFFE74C3C),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF8E8E93),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF2D3142),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on,
                size: 14,
                color: Color(0xFFE74C3C),
              ),
              const SizedBox(width: 4),
              Text(
                location,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFE74C3C),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey[200]!,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: imageOnRight
            ? [
                contentWidget,
                const SizedBox(width: 12),
                imageWidget,
              ]
            : [
                imageWidget,
                const SizedBox(width: 12),
                contentWidget,
              ],
      ),
    );
  }
}
