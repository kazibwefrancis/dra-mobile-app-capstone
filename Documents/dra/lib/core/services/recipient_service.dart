import 'dart:io';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/recipient_stats.dart';
import '../models/donation.dart';

class RecipientService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get recipient statistics
  Future<RecipientStats> getStats(String organizationId) async {
    try {
      final response = await _supabase.rpc(
        'get_recipient_stats',
        params: {'p_organization_id': organizationId},
      );

      if (response == null || (response as List).isEmpty) {
        return RecipientStats.empty();
      }

      return RecipientStats.fromJson(
        (response as List).first as Map<String, dynamic>,
      );
    } catch (e) {
      throw Exception('Failed to get recipient stats: $e');
    }
  }

  /// Get donations for a specific organization
  Future<List<Donation>> getDonations(
    String organizationId, {
    String?
    status, // Filter by pickup_status: 'pending_pickup', 'picked_up', 'in_transit', 'delivered'
  }) async {
    try {
      print(
        'DEBUG: Fetching donations for org: $organizationId, status: $status',
      );

      // Query donations where this organization is the destination
      var query = _supabase
          .from('donations')
          .select('''
            id,
            title,
            description,
            quantity_est_kg,
            storage_condition,
            pickup_window_from,
            pickup_window_to,
            latitude,
            longitude,
            location_name,
            photos,
            status,
            pickup_status,
            created_at,
            donor_id,
            destination_organization_id,
            donor_phone,
            pickup_address,
            destination_address,
            received_message,
            received_photo_url,
            delivery_confirmed_at
          ''')
          .eq('destination_organization_id', organizationId);

      // Filter by pickup_status if provided
      if (status != null) {
        // Map frontend filter names to actual pickup_status values
        if (status == 'pending') {
          query = query.inFilter('pickup_status', [
            'pending_pickup',
            'picked_up',
            'in_transit',
          ]);
        } else {
          query = query.eq('pickup_status', status);
        }
      }

      final response = await query.order('created_at', ascending: false);

      print('DEBUG: Got ${(response as List).length} donations');

      // Convert to donations
      final donations = <Donation>[];
      for (final data in response) {
        try {
          donations.add(Donation.fromJson(data as Map<String, dynamic>));
        } catch (e) {
          print('ERROR: Failed to parse donation: $e');
          print('Data: $data');
        }
      }

      print('DEBUG: Successfully parsed ${donations.length} donations');
      return donations;
    } catch (e) {
      print('ERROR: Failed to get donations: $e');
      throw Exception('Failed to get donations: $e');
    }
  }

  /// Mark donation as received with thank you message and photo
  Future<void> markAsReceived({
    required String donationId,
    required String message,
    File? photo,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    try {
      String? photoUrl;

      // Upload photo if provided
      if (photo != null || photoBytes != null) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final fileExt =
            photoName?.split('.').last ?? photo?.path.split('.').last ?? 'jpg';
        final fileName = 'received_$timestamp.$fileExt';
        final filePath = '$donationId/$fileName';

        // Use bytes for web, file for mobile
        if (photoBytes != null) {
          await _supabase.storage
              .from('pickup-photos')
              .uploadBinary(filePath, photoBytes);
        } else if (photo != null) {
          await _supabase.storage.from('pickup-photos').upload(filePath, photo);
        }

        photoUrl = _supabase.storage
            .from('pickup-photos')
            .getPublicUrl(filePath);
      }

      // Update donation with received info and change status to completed/delivered
      await _supabase
          .from('donations')
          .update({
            'status': 'completed',
            'pickup_status': 'delivered',
            'received_message': message,
            'delivery_confirmed_at': DateTime.now().toIso8601String(),
            if (photoUrl != null) 'received_photo_url': photoUrl,
          })
          .eq('id', donationId);
    } catch (e) {
      throw Exception('Failed to mark as received: $e');
    }
  }

  /// Get donation by ID with full details
  Future<Donation> getDonationById(String donationId) async {
    try {
      final response = await _supabase
          .from('donations')
          .select('''
            id,
            client_id,
            title,
            description,
            quantity_est_kg,
            storage_condition,
            pickup_window_from,
            pickup_window_to,
            latitude,
            longitude,
            location_name,
            photos,
            status,
            pickup_status,
            created_at,
            donor_id,
            donor_type,
            receiver_id,
            visibility,
            destination_organization_id,
            donor_phone,
            pickup_address,
            destination_address,
            delivery_method,
            delivery_person_name,
            delivery_person_phone,
            pickup_confirmed_at,
            delivery_confirmed_at,
            received_by_name,
            received_by_phone,
            received_photo_url,
            received_message,
            total_meals_est
          ''')
          .eq('id', donationId)
          .single();

      return Donation.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to get donation: $e');
    }
  }
}
