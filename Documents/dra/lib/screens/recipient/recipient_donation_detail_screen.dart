import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/models/donation.dart';
import '../../core/services/recipient_service.dart';

class RecipientDonationDetailScreen extends StatefulWidget {
  final String donationId;

  const RecipientDonationDetailScreen({Key? key, required this.donationId})
    : super(key: key);

  @override
  State<RecipientDonationDetailScreen> createState() =>
      _RecipientDonationDetailScreenState();
}

class _RecipientDonationDetailScreenState
    extends State<RecipientDonationDetailScreen> {
  final RecipientService _recipientService = RecipientService();

  Donation? _donation;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDonation();
  }

  Future<void> _loadDonation() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final donation = await _recipientService.getDonationById(
        widget.donationId,
      );
      setState(() {
        _donation = donation;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFF4DB8AC),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Donation Details',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF4DB8AC)),
            )
          : _error != null
          ? _buildErrorState()
          : _donation == null
          ? _buildNotFoundState()
          : _buildContent(),
      bottomNavigationBar:
          _donation != null &&
              (_donation!.pickupStatus == 'pending_pickup' ||
                  _donation!.pickupStatus == 'picked_up' ||
                  _donation!.pickupStatus == 'in_transit')
          ? _buildBottomBar()
          : null,
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Failed to load donation',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadDonation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4DB8AC),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotFoundState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Donation not found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final donation = _donation!;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: _getStatusColor(donation.pickupStatus),
            child: Row(
              children: [
                Icon(
                  _getStatusIcon(donation.pickupStatus),
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getStatusTitle(donation.pickupStatus),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _getStatusDescription(donation.pickupStatus),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Food Details Card
                _buildCard(
                  title: 'Food Details',
                  icon: Icons.fastfood,
                  children: [
                    _buildDetailRow('Title', donation.title),
                    _buildDetailRow('Description', donation.description),
                    _buildDetailRow('Quantity', '${donation.quantityEstKg} kg'),
                    _buildDetailRow(
                      'Estimated Meals',
                      '${(donation.quantityEstKg * 3).floor()} meals',
                    ),
                    _buildDetailRow(
                      'Storage',
                      donation.storageCondition.value
                          .replaceAll('_', ' ')
                          .toUpperCase(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Donor Information Card
                _buildCard(
                  title: 'Donor Information',
                  icon: Icons.person,
                  children: [
                    if (donation.donorName != null)
                      _buildDetailRow('Name', donation.donorName!),
                    if (donation.donorPhone != null)
                      _buildDetailRow('Phone', donation.donorPhone!),
                    _buildDetailRow(
                      'Donor Type',
                      donation.donorType.toUpperCase(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Pickup Details Card
                _buildCard(
                  title: 'Pickup Details',
                  icon: Icons.location_on,
                  children: [
                    if (donation.pickupAddress != null)
                      _buildDetailRow(
                        'Pickup Address',
                        donation.pickupAddress!,
                      ),
                    _buildDetailRow(
                      'Pickup Window',
                      '${DateFormat('MMM dd, yyyy').format(donation.pickupWindowFrom)}\n'
                          '${DateFormat('hh:mm a').format(donation.pickupWindowFrom)} - '
                          '${DateFormat('hh:mm a').format(donation.pickupWindowTo)}',
                    ),
                    if (donation.locationName != null)
                      _buildDetailRow('Location', donation.locationName!),
                  ],
                ),
                const SizedBox(height: 16),

                // Photos
                if (donation.photos.isNotEmpty) ...[
                  _buildCard(
                    title: 'Photos',
                    icon: Icons.photo_library,
                    children: [
                      SizedBox(
                        height: 120,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: donation.photos.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  donation.photos[index],
                                  width: 120,
                                  height: 120,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 120,
                                      height: 120,
                                      color: Colors.grey[300],
                                      child: const Icon(
                                        Icons.image_not_supported,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                // Delivery Confirmation (shown after delivered)
                if (donation.pickupStatus == 'delivered') ...[
                  _buildCard(
                    title: 'Delivery Confirmation',
                    icon: Icons.check_circle,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB4D766).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: const Color(0xFFB4D766),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'This donation has been successfully received',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF2D3142),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (donation.receivedMessage != null) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Thank You Message:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D3142),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          donation.receivedMessage!,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[700],
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (donation.receivedPhotoUrl != null) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Confirmation Photo:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D3142),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            donation.receivedPhotoUrl!,
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 200,
                                color: Colors.grey[200],
                                child: const Center(
                                  child: Icon(Icons.image_not_supported),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      if (donation.deliveryConfirmedAt != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Confirmed on ${DateFormat('MMM dd, yyyy \'at\' hh:mm a').format(donation.deliveryConfirmedAt!)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                // Timeline
                _buildCard(
                  title: 'Status Timeline',
                  icon: Icons.timeline,
                  children: [
                    _buildTimelineItem(
                      'Donation Created',
                      DateFormat(
                        'MMM dd, yyyy hh:mm a',
                      ).format(donation.createdAt),
                      true,
                    ),
                    if (donation.pickupConfirmedAt != null)
                      _buildTimelineItem(
                        'Pickup Confirmed',
                        DateFormat(
                          'MMM dd, yyyy hh:mm a',
                        ).format(donation.pickupConfirmedAt!),
                        true,
                      ),
                    if (donation.deliveryConfirmedAt != null)
                      _buildTimelineItem(
                        'Delivered',
                        DateFormat(
                          'MMM dd, yyyy hh:mm a',
                        ).format(donation.deliveryConfirmedAt!),
                        true,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF4DB8AC), size: 24),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3142),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3142),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(String title, String time, bool isCompleted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: isCompleted ? const Color(0xFF4DB8AC) : Colors.grey[300],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isCompleted
                        ? const Color(0xFF2D3142)
                        : Colors.grey[600],
                  ),
                ),
                Text(
                  time,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: () async {
            final result = await Navigator.pushNamed(
              context,
              '/mark-donation-received',
              arguments: _donation,
            );

            if (result == true && mounted) {
              // Donation was marked as received, go back to list
              Navigator.pop(context, true);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8BC34A),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.check_circle, size: 24),
              SizedBox(width: 8),
              Text(
                'Mark as Received',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending_pickup':
        return Colors.orange;
      case 'picked_up':
        return Colors.blue;
      case 'in_transit':
        return Colors.purple;
      case 'delivered':
        return const Color(0xFF8BC34A);
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending_pickup':
        return Icons.schedule;
      case 'picked_up':
        return Icons.inventory_2;
      case 'in_transit':
        return Icons.local_shipping;
      case 'delivered':
        return Icons.check_circle;
      default:
        return Icons.info;
    }
  }

  String _getStatusTitle(String status) {
    switch (status) {
      case 'pending_pickup':
        return 'Pending Pickup';
      case 'picked_up':
        return 'Picked Up';
      case 'in_transit':
        return 'In Transit';
      case 'delivered':
        return 'Delivered';
      default:
        return 'Unknown Status';
    }
  }

  String _getStatusDescription(String status) {
    switch (status) {
      case 'pending_pickup':
        return 'Waiting for donor to confirm pickup';
      case 'picked_up':
        return 'Donation has been picked up';
      case 'in_transit':
        return 'Donation is on its way';
      case 'delivered':
        return 'Donation has been delivered';
      default:
        return '';
    }
  }
}
