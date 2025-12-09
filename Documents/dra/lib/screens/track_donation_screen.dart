import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../core/models/donation.dart';
import '../core/models/organization.dart';
import '../core/providers/auth_provider.dart';
import '../core/constants/enums.dart';

class TrackDonationScreen extends StatefulWidget {
  const TrackDonationScreen({Key? key}) : super(key: key);

  @override
  State<TrackDonationScreen> createState() => _TrackDonationScreenState();
}

class _TrackDonationScreenState extends State<TrackDonationScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  String _selectedFilter = 'All';
  List<Donation> _donations = [];
  Map<String, Organization> _organizations = {};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDonations();
  }

  Future<void> _loadDonations() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final authProvider = context.read<AuthProvider>();
      if (authProvider.user == null) {
        setState(() {
          _error = 'Please sign in to view your donations';
          _isLoading = false;
        });
        return;
      }

      // Fetch user's donations with organization details
      final response = await _supabase
          .from('donations')
          .select('*')
          .eq('donor_id', authProvider.user!.id)
          .order('created_at', ascending: false);

      final donations = (response as List)
          .map((json) => Donation.fromJson(json as Map<String, dynamic>))
          .toList();

      // Fetch organizations for donations that have destination_organization_id
      final orgIds = donations
          .where((d) => d.destinationOrganizationId != null)
          .map((d) => d.destinationOrganizationId!)
          .toSet()
          .toList();

      if (orgIds.isNotEmpty) {
        final orgsResponse = await _supabase
            .from('organizations')
            .select()
            .inFilter('id', orgIds);

        final orgs = (orgsResponse as List)
            .map((json) => Organization.fromJson(json as Map<String, dynamic>))
            .toList();

        _organizations = {for (var org in orgs) org.id: org};
      }

      setState(() {
        _donations = donations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load donations: $e';
        _isLoading = false;
      });
    }
  }

  List<Donation> get _filteredDonations {
    if (_selectedFilter == 'All') {
      return _donations;
    }

    return _donations.where((donation) {
      switch (_selectedFilter) {
        case 'Pending Pickup':
          return donation.pickupStatus == 'pending_pickup';
        case 'In Transit':
          return donation.pickupStatus == 'picked_up' ||
              donation.pickupStatus == 'in_transit';
        case 'Delivered':
          return donation.pickupStatus == 'delivered';
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _confirmPickup(Donation donation) async {
    try {
      await _supabase
          .from('donations')
          .update({
            'pickup_status': 'picked_up',
            'pickup_confirmed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', donation.id!);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pickup confirmed! Status updated to Picked Up'),
          backgroundColor: Color(0xFF4DB8AC),
        ),
      );

      _loadDonations();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to confirm pickup: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _markInTransit(Donation donation) async {
    try {
      await _supabase
          .from('donations')
          .update({'pickup_status': 'in_transit'})
          .eq('id', donation.id!);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Donation marked as In Transit'),
          backgroundColor: Color(0xFF4DB8AC),
        ),
      );

      _loadDonations();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header
          SizedBox(
            width: double.infinity,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4DB8AC), Color(0xFF5EBDB2)],
                ),
              ),
              child: Stack(
                children: [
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Track Donation',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.refresh,
                                color: Colors.white,
                              ),
                              onPressed: _loadDonations,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Monitor your donations from pickup to delivery',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Filter Tabs
          Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildFilterButton('All'),
                  const SizedBox(width: 12),
                  _buildFilterButton('Pending Pickup'),
                  const SizedBox(width: 12),
                  _buildFilterButton('In Transit'),
                  const SizedBox(width: 12),
                  _buildFilterButton('Delivered'),
                ],
              ),
            ),
          ),
          // Donations List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF4DB8AC)),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadDonations,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4DB8AC),
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : _filteredDonations.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4DB8AC).withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _selectedFilter == 'All'
                                  ? Icons.track_changes
                                  : Icons.inbox_outlined,
                              size: 64,
                              color: const Color(0xFF4DB8AC),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            _selectedFilter == 'All'
                                ? 'No Donations Yet'
                                : 'No $_selectedFilter Donations',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2D3142),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _selectedFilter == 'All'
                                ? 'Start making a difference today!\nCreate your first donation to help those in need.'
                                : 'Change filters to see other donations',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                              height: 1.5,
                            ),
                          ),
                          if (_selectedFilter == 'All') ...[
                            const SizedBox(height: 32),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  '/create-donation',
                                );
                              },
                              icon: const Icon(Icons.add_circle_outline),
                              label: const Text('Create Donation'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4DB8AC),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadDonations,
                    color: const Color(0xFF4DB8AC),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      itemCount: _filteredDonations.length,
                      itemBuilder: (context, index) {
                        final donation = _filteredDonations[index];
                        final organization =
                            donation.destinationOrganizationId != null
                            ? _organizations[donation.destinationOrganizationId]
                            : null;
                        return _buildDonationCard(donation, organization);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(String label) {
    bool isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFB4D766) : Colors.white,
          border: Border.all(
            color: isSelected ? const Color(0xFFB4D766) : Colors.grey[300]!,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildDonationCard(Donation donation, Organization? organization) {
    final statusInfo = _getPickupStatusInfo(donation.pickupStatus);
    final destination =
        organization?.name ?? donation.destinationAddress ?? 'Not specified';
    final shortId = donation.id?.substring(0, 8).toUpperCase() ?? 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with ID, Title and Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      donation.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D3142),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID: $shortId',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusInfo['color'].withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      statusInfo['icon'],
                      size: 14,
                      color: statusInfo['color'],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      statusInfo['label'],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusInfo['color'],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tracking Timeline
          _buildTrackingTimeline(donation),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Package Details
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDetailItem('Destination', destination, Icons.location_on),
              _buildDetailItem(
                'Created',
                DateFormat('MMM d, yyyy').format(donation.createdAt),
                Icons.calendar_today,
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDetailItem(
                'Quantity',
                '${donation.quantityEstKg.toStringAsFixed(1)} kg',
                Icons.scale,
              ),
              if (donation.deliveryMethod != null)
                _buildDetailItem(
                  'Delivery',
                  _formatDeliveryMethod(donation.deliveryMethod!),
                  Icons.local_shipping,
                ),
            ],
          ),

          // Action Buttons
          if (donation.pickupStatus == 'pending_pickup') ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _confirmPickup(donation),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Confirm Pickup'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB4D766),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],

          if (donation.pickupStatus == 'picked_up') ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _markInTransit(donation),
                icon: const Icon(Icons.local_shipping),
                label: const Text('Mark as In Transit'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4DB8AC),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],

          // Show thank you message and photo when delivered
          if (donation.pickupStatus == 'delivered') ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFB4D766), Color(0xFFA9D18E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFB4D766).withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.favorite, color: Color(0xFFB4D766)),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your kindness made it! 💚',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (donation.receivedMessage != null &&
                      donation.receivedMessage!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        donation.receivedMessage!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF2D3142),
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                  if (donation.receivedPhotoUrl != null) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.network(
                          donation.receivedPhotoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.white.withOpacity(0.8),
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Color(0xFF4DB8AC),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                  if ((donation.receivedMessage == null ||
                          donation.receivedMessage!.trim().isEmpty) &&
                      donation.receivedPhotoUrl == null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'The recipient confirmed safe delivery of your donation. Thank you!',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF2D3142),
                        ),
                      ),
                    ),
                  ],
                  if (donation.deliveryConfirmedAt != null) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Delivered on ${DateFormat('MMM d, yyyy \\at h:mm a').format(donation.deliveryConfirmedAt!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrackingTimeline(Donation donation) {
    return Row(
      children: [
        _buildTimelineStep(
          'Created',
          true,
          donation.pickupStatus != 'pending_pickup',
          Colors.grey,
        ),
        _buildTimelineConnector(donation.pickupStatus != 'pending_pickup'),
        _buildTimelineStep(
          'Picked Up',
          donation.pickupStatus == 'picked_up' ||
              donation.pickupStatus == 'in_transit' ||
              donation.pickupStatus == 'delivered',
          donation.pickupStatus == 'in_transit' ||
              donation.pickupStatus == 'delivered',
          const Color(0xFFFFEB3B),
        ),
        _buildTimelineConnector(
          donation.pickupStatus == 'in_transit' ||
              donation.pickupStatus == 'delivered',
        ),
        _buildTimelineStep(
          'In Transit',
          donation.pickupStatus == 'in_transit' ||
              donation.pickupStatus == 'delivered',
          donation.pickupStatus == 'delivered',
          const Color(0xFF4DB8AC),
        ),
        _buildTimelineConnector(donation.pickupStatus == 'delivered'),
        _buildTimelineStep(
          'Delivered',
          donation.pickupStatus == 'delivered',
          false,
          const Color(0xFFB4D766),
        ),
      ],
    );
  }

  Widget _buildTimelineStep(
    String label,
    bool isActive,
    bool isCompleted,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isActive ? color : Colors.grey[300],
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? color : Colors.grey[400]!,
              width: 2,
            ),
          ),
          child: isCompleted
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 60,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9,
              color: isActive ? color : Colors.grey[500],
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineConnector(bool isActive) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 20),
        color: isActive ? const Color(0xFF4DB8AC) : Colors.grey[300],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFFB4D766)),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3142),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getPickupStatusInfo(String status) {
    switch (status) {
      case 'pending_pickup':
        return {
          'label': 'Pending Pickup',
          'color': Colors.grey[600],
          'icon': Icons.schedule,
        };
      case 'picked_up':
        return {
          'label': 'Picked Up',
          'color': const Color(0xFFFFEB3B),
          'icon': Icons.check_circle,
        };
      case 'in_transit':
        return {
          'label': 'In Transit',
          'color': const Color(0xFF4DB8AC),
          'icon': Icons.local_shipping,
        };
      case 'delivered':
        return {
          'label': 'Received',
          'color': const Color(0xFFB4D766),
          'icon': Icons.done_all,
        };
      default:
        return {
          'label': 'Unknown',
          'color': Colors.grey,
          'icon': Icons.help_outline,
        };
    }
  }

  String _formatDeliveryMethod(String method) {
    switch (method) {
      case 'boda':
        return 'Boda Boda';
      case 'vehicle':
        return 'Vehicle';
      case 'self_delivery':
        return 'Self Delivery';
      case 'courier':
        return 'Courier';
      default:
        return method;
    }
  }
}
