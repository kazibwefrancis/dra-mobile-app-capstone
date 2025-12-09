import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/providers/pickup_provider.dart';
import '../../core/models/pickup.dart';
import '../../core/constants/enums.dart';
import '../../core/utils/location_utils.dart';

class PickupTrackingScreen extends StatefulWidget {
  final String pickupId;

  const PickupTrackingScreen({Key? key, required this.pickupId})
    : super(key: key);

  @override
  State<PickupTrackingScreen> createState() => _PickupTrackingScreenState();
}

class _PickupTrackingScreenState extends State<PickupTrackingScreen> {
  final MapController _mapController = MapController();
  Timer? _locationUpdateTimer;
  LatLng? _driverLocation;

  @override
  void initState() {
    super.initState();
    _loadPickupData();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPickupData() async {
    // Load pickup details from provider
    // In a real app, you'd fetch this from the API
  }

  void _startLocationUpdates() {
    // Poll for driver location updates every 10 seconds
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 10), (
      timer,
    ) async {
      final provider = context.read<PickupProvider>();
      // In production, this would fetch from GET /pickups/:id/location
      // or listen to FCM messages for real-time updates

      // For now, we'll just refresh the pickup data
      // which should include updated driver location
    });
  }

  Future<void> _capturePhoto(PickupStatus newStatus) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera);

    if (image == null) return;

    if (!mounted) return;

    if (newStatus == PickupStatus.picked) {
      await _showPickupConfirmation(File(image.path));
    } else if (newStatus == PickupStatus.delivered) {
      await _showDeliveryConfirmation(File(image.path));
    }
  }

  Future<void> _showPickupConfirmation(File photoFile) async {
    final staffNameController = TextEditingController();
    final notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Pickup'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  photoFile,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: staffNameController,
                decoration: const InputDecoration(
                  labelText: 'Staff Name *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (staffNameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter staff name')),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8BC34A),
            ),
            child: const Text('Confirm Pickup'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // Update donation pickup_status directly since we're not using pickups table
      try {
        await Supabase.instance.client
            .from('donations')
            .update({'pickup_status': 'picked_up'})
            .eq('id', widget.pickupId); // Using pickupId as donationId for now

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pickup confirmed successfully!'),
              backgroundColor: Color(0xFF8BC34A),
            ),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to confirm pickup: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
      return;
    }

    staffNameController.dispose();
    notesController.dispose();
  }

  Future<void> _showDeliveryConfirmation(File photoFile) async {
    final staffNameController = TextEditingController();
    final notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delivery'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  photoFile,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: staffNameController,
                decoration: const InputDecoration(
                  labelText: 'Receiver Staff Name *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (staffNameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter staff name')),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8BC34A),
            ),
            child: const Text('Confirm Delivery'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<PickupProvider>().updatePickupStatus(
        pickupId: widget.pickupId,
        status: PickupStatus.delivered,
        photo: photoFile,
        staffName: staffNameController.text,
        notes: notesController.text.isNotEmpty ? notesController.text : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Delivery confirmed!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }

    staffNameController.dispose();
    notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pickup Tracking'),
        backgroundColor: const Color(0xFF4DB8AC),
      ),
      body: Consumer<PickupProvider>(
        builder: (context, provider, child) {
          // For demo purposes, using mock data
          // In production, this would come from provider.pickups
          final pickup = _getMockPickup();

          return Column(
            children: [
              // Map view
              Expanded(
                flex: 2,
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: const LatLng(0.3476, 32.5825), // Kampala
                    initialZoom: 13.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.dra.ug',
                    ),
                    MarkerLayer(
                      markers: [
                        // Donor location
                        Marker(
                          point: const LatLng(0.3476, 32.5825),
                          width: 40,
                          height: 40,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'Pickup',
                                  style: TextStyle(fontSize: 10),
                                ),
                              ),
                              const Icon(
                                Icons.location_pin,
                                color: Colors.blue,
                                size: 30,
                              ),
                            ],
                          ),
                        ),
                        // Receiver location
                        Marker(
                          point: const LatLng(0.3176, 32.6025),
                          width: 40,
                          height: 40,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'Delivery',
                                  style: TextStyle(fontSize: 10),
                                ),
                              ),
                              const Icon(
                                Icons.location_pin,
                                color: Colors.green,
                                size: 30,
                              ),
                            ],
                          ),
                        ),
                        // Driver location (if available)
                        if (_driverLocation != null)
                          Marker(
                            point: _driverLocation!,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.local_shipping,
                              color: Color(0xFF4DB8AC),
                              size: 36,
                            ),
                          ),
                      ],
                    ),
                    // Route polyline
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [
                            const LatLng(0.3476, 32.5825),
                            const LatLng(0.3326, 32.5925),
                            const LatLng(0.3176, 32.6025),
                          ],
                          strokeWidth: 4,
                          color: const Color(0xFF4DB8AC),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Status timeline
              Expanded(
                flex: 1,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pickup Status',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildStatusTimeline(pickup.status),
                        const SizedBox(height: 20),
                        // Action buttons
                        if (pickup.status == PickupStatus.inProgress)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _capturePhoto(PickupStatus.picked),
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('Confirm Pickup with Photo'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8BC34A),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        if (pickup.status == PickupStatus.picked)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _capturePhoto(PickupStatus.delivered),
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('Confirm Delivery with Photo'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8BC34A),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusTimeline(PickupStatus currentStatus) {
    final statuses = [
      PickupStatus.pending,
      PickupStatus.assigned,
      PickupStatus.inProgress,
      PickupStatus.picked,
      PickupStatus.delivered,
    ];

    final currentIndex = statuses.indexOf(currentStatus);

    return Column(
      children: statuses.asMap().entries.map((entry) {
        final index = entry.key;
        final status = entry.value;
        final isCompleted = index <= currentIndex;
        final isCurrent = index == currentIndex;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? const Color(0xFF4DB8AC)
                        : Colors.grey.shade300,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isCompleted && !isCurrent
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: isCompleted
                                  ? Colors.white
                                  : Colors.grey.shade600,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
                if (index < statuses.length - 1)
                  Container(
                    width: 2,
                    height: 40,
                    color: isCompleted
                        ? const Color(0xFF4DB8AC)
                        : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getStatusLabel(status),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: isCurrent
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isCompleted
                            ? Colors.black87
                            : Colors.grey.shade600,
                      ),
                    ),
                    if (isCurrent)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'In Progress',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade700,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    if (isCompleted && !isCurrent)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          DateFormat('MMM dd, HH:mm').format(DateTime.now()),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  String _getStatusLabel(PickupStatus status) {
    switch (status) {
      case PickupStatus.pending:
        return 'Request Received';
      case PickupStatus.assigned:
        return 'Driver Assigned';
      case PickupStatus.inProgress:
        return 'On the Way to Pickup';
      case PickupStatus.picked:
        return 'Food Picked Up';
      case PickupStatus.delivered:
        return 'Delivered';
      default:
        return 'Unknown';
    }
  }

  // Mock data for demonstration
  Pickup _getMockPickup() {
    return Pickup(
      id: widget.pickupId,
      donationId: 'donation-123',
      orgId: 'org-123',
      status: PickupStatus.inProgress,
      requestedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}
