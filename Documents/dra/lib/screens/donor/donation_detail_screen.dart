import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/providers/donation_provider.dart';
import '../../core/models/donation.dart';
import '../../core/constants/enums.dart';

class DonationDetailScreen extends StatefulWidget {
  final String donationId;

  const DonationDetailScreen({
    Key? key,
    required this.donationId,
  }) : super(key: key);

  @override
  State<DonationDetailScreen> createState() => _DonationDetailScreenState();
}

class _DonationDetailScreenState extends State<DonationDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DonationProvider>().selectDonation(widget.donationId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation Details'),
        backgroundColor: const Color(0xFF4DB8AC),
      ),
      body: Consumer<DonationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.selectedDonation == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    provider.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      provider.selectDonation(widget.donationId);
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final donation = provider.selectedDonation;
          if (donation == null) {
            return const Center(child: Text('Donation not found'));
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Photos carousel
                if (donation.photos.isNotEmpty)
                  SizedBox(
                    height: 300,
                    child: PageView.builder(
                      itemCount: donation.photos.length,
                      itemBuilder: (context, index) {
                        return CachedNetworkImage(
                          imageUrl: donation.photos[index],
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey.shade300,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade300,
                            child: const Icon(
                              Icons.image_not_supported,
                              size: 64,
                            ),
                          ),
                        );
                      },
                    ),
                  )
                else
                  Container(
                    height: 300,
                    color: Colors.grey.shade200,
                    child: Center(
                      child: Icon(
                        Icons.fastfood,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title and status
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              donation.title,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _buildStatusBadge(donation.status),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Description
                      Text(
                        donation.description,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade700,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Details section
                      _buildDetailRow(
                        Icons.scale,
                        'Quantity',
                        '${donation.quantityEstKg} kg',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.ac_unit,
                        'Storage',
                        _getStorageConditionLabel(donation.storageCondition),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.access_time,
                        'Pickup Window',
                        '${DateFormat('MMM dd, HH:mm').format(donation.pickupWindowFrom)} - ${DateFormat('HH:mm').format(donation.pickupWindowTo)}',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.location_on,
                        'Location',
                        donation.locationName ?? 'Unknown location',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.visibility,
                        'Visibility',
                        donation.visibility == 'public' ? 'Public' : 'Private',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.calendar_today,
                        'Created',
                        DateFormat('MMM dd, yyyy HH:mm').format(donation.createdAt),
                      ),

                      // Donor info
                      if (donation.donor != null) ...[
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 16),
                        const Text(
                          'Donor Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          Icons.person,
                          'Name',
                          donation.donor!.name,
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          Icons.email,
                          'Email',
                          donation.donor!.email,
                        ),
                        if (donation.donor!.orgName != null) ...[
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.business,
                            'Organization',
                            donation.donor!.orgName!,
                          ),
                        ],
                      ],

                      // Receiver info
                      if (donation.receiver != null) ...[
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 16),
                        const Text(
                          'Receiver Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          Icons.person,
                          'Name',
                          donation.receiver!.name,
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow(
                          Icons.email,
                          'Email',
                          donation.receiver!.email,
                        ),
                        if (donation.receiver!.orgName != null) ...[
                          const SizedBox(height: 12),
                          _buildDetailRow(
                            Icons.business,
                            'Organization',
                            donation.receiver!.orgName!,
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: const Color(0xFF4DB8AC),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(DonationStatus status) {
    Color backgroundColor;
    Color textColor;
    String label = _getStatusLabel(status);

    switch (status) {
      case DonationStatus.available:
        backgroundColor = Colors.green.shade100;
        textColor = Colors.green.shade700;
        break;
      case DonationStatus.requested:
        backgroundColor = Colors.orange.shade100;
        textColor = Colors.orange.shade700;
        break;
      case DonationStatus.inTransit:
        backgroundColor = Colors.blue.shade100;
        textColor = Colors.blue.shade700;
        break;
      case DonationStatus.completed:
        backgroundColor = Colors.grey.shade100;
        textColor = Colors.grey.shade700;
        break;
      case DonationStatus.cancelled:
        backgroundColor = Colors.red.shade100;
        textColor = Colors.red.shade700;
        break;
      default:
        backgroundColor = Colors.grey.shade100;
        textColor = Colors.grey.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  String _getStatusLabel(DonationStatus status) {
    switch (status) {
      case DonationStatus.available:
        return 'Available';
      case DonationStatus.requested:
        return 'Requested';
      case DonationStatus.inTransit:
        return 'In Transit';
      case DonationStatus.completed:
        return 'Completed';
      case DonationStatus.cancelled:
        return 'Cancelled';
      default:
        return 'Unknown';
    }
  }

  String _getStorageConditionLabel(StorageCondition condition) {
    switch (condition) {
      case StorageCondition.frozen:
        return 'Frozen';
      case StorageCondition.refrigerated:
        return 'Refrigerated';
      case StorageCondition.roomTemp:
        return 'Room Temperature';
      case StorageCondition.hot:
        return 'Hot';
    }
  }
}
