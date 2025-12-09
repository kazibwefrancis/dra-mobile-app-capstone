import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/donation.dart';
import '../constants/enums.dart';
import '../constants/supabase_constants.dart';

class SupabaseDonationService {
  final SupabaseClient _supabase;
  final _uuid = const Uuid();

  SupabaseDonationService(this._supabase);

  Future<List<Donation>> getDonations({
    double? latitude,
    double? longitude,
    double? radiusKm,
    DonationStatus? status,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      if (latitude != null && longitude != null && radiusKm != null) {
        // Use the PostGIS function for nearby donations
        final response = await _supabase.rpc(
          'get_nearby_donations',
          params: {
            'user_lat': latitude,
            'user_lng': longitude,
            'radius_km': radiusKm,
            'donation_status': status?.value ?? 'available',
          },
        );

        return (response as List)
            .map((json) => Donation.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        // Regular query with pagination
        PostgrestFilterBuilder query = _supabase
            .from(SupabaseConstants.donationsTable)
            .select('*, donor:donor_id(*), receiver:receiver_id(*)')
            .eq('visibility', 'public');

        if (status != null) {
          query = query.eq('status', status.value);
        }

        final response = await query
            .order('created_at', ascending: false)
            .range((page - 1) * perPage, page * perPage - 1);

        return (response as List)
            .map((json) => Donation.fromJson(json as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      throw Exception('Failed to fetch donations: $e');
    }
  }

  Future<List<Donation>> getMyDonations() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      final response = await _supabase
          .from(SupabaseConstants.donationsTable)
          .select('*, donor:donor_id(*), receiver:receiver_id(*)')
          .eq('donor_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Donation.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch my donations: $e');
    }
  }

  Future<List<Donation>> getUserDonations(String userId) async {
    try {
      final response = await _supabase
          .from(SupabaseConstants.donationsTable)
          .select('*, donor:donor_id(*), receiver:receiver_id(*)')
          .eq('donor_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Donation.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch user donations: $e');
    }
  }

  Future<Donation> getDonation(String id) async {
    try {
      final response = await _supabase
          .from(SupabaseConstants.donationsTable)
          .select('*, donor:donor_id(*), receiver:receiver_id(*)')
          .eq('id', id)
          .single();

      return Donation.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch donation: $e');
    }
  }

  Future<Donation> createDonation({
    required String title,
    required String description,
    required double quantityEstKg,
    required StorageCondition storageCondition,
    required DateTime pickupFrom,
    required DateTime pickupTo,
    required double latitude,
    required double longitude,
    required List<File> photos,
    String? foodCategory,
    DateTime? expiryDate,
    String? donorPhone,
    String? pickupAddress,
    String? destinationAddress,
    String? destinationOrganizationId,
    String? deliveryMethod,
    String? deliveryPersonName,
    String? deliveryPersonPhone,
    String visibility = 'public',
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      print('DEBUG: Creating donation for user: $userId');

      // Upload photos
      final photoUrls = <String>[];
      for (var i = 0; i < photos.length; i++) {
        final photoUrl = await _uploadPhoto(
          photos[i],
          'donation_${_uuid.v4()}_$i',
        );
        photoUrls.add(photoUrl);
      }

      // Get location name (reverse geocoding)
      String? locationName;
      // You can implement reverse geocoding here if needed

      final Map<String, dynamic> donationData = {
        'donor_id': userId,
        'title': title,
        'description': description,
        'quantity_est_kg': quantityEstKg,
        'storage_condition': storageCondition.value,
        'pickup_window_from': pickupFrom.toIso8601String(),
        'pickup_window_to': pickupTo.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'location': 'POINT($longitude $latitude)',
        'location_name': pickupAddress ?? locationName,
        'photos': photoUrls,
        'visibility': visibility,
        'status': 'available',
        'pickup_status': 'pending_pickup',
        'client_id': _uuid.v4(),
        if (destinationOrganizationId != null)
          'destination_organization_id': destinationOrganizationId,
        if (donorPhone != null) 'donor_phone': donorPhone,
        if (pickupAddress != null) 'pickup_address': pickupAddress,
        if (destinationAddress != null)
          'destination_address': destinationAddress,
        'total_meals_est': (quantityEstKg * 3).floor(),
      };

      print('DEBUG: Donation data: $donationData');

      final response = await _supabase
          .from(SupabaseConstants.donationsTable)
          .insert(donationData)
          .select()
          .single();

      print('DEBUG: Donation created successfully: ${response['id']}');
      return Donation.fromJson(response);
    } catch (e) {
      print('ERROR: Failed to create donation: $e');
      print('ERROR: Exception type: ${e.runtimeType}');
      throw Exception('Failed to create donation: $e');
    }
  }

  Future<void> cancelDonation(String id) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      await _supabase
          .from(SupabaseConstants.donationsTable)
          .update({'status': 'cancelled'})
          .eq('id', id)
          .eq('donor_id', userId);
    } catch (e) {
      throw Exception('Failed to cancel donation: $e');
    }
  }

  Future<String> _uploadPhoto(File photo, String fileName) async {
    try {
      final bytes = await photo.readAsBytes();
      final filePath = '$fileName.jpg';

      await _supabase.storage
          .from(SupabaseConstants.donationPhotosBucket)
          .uploadBinary(filePath, bytes);

      return _supabase.storage
          .from(SupabaseConstants.donationPhotosBucket)
          .getPublicUrl(filePath);
    } catch (e) {
      throw Exception('Failed to upload photo: $e');
    }
  }

  // Realtime subscription for donations
  RealtimeChannel subscribeToDonations({
    required Function(Donation) onInsert,
    required Function(Donation) onUpdate,
    required Function(String) onDelete,
  }) {
    return _supabase
        .channel('donations')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: SupabaseConstants.donationsTable,
          callback: (payload) {
            final donation = Donation.fromJson(payload.newRecord);
            onInsert(donation);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: SupabaseConstants.donationsTable,
          callback: (payload) {
            final donation = Donation.fromJson(payload.newRecord);
            onUpdate(donation);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: SupabaseConstants.donationsTable,
          callback: (payload) {
            onDelete(payload.oldRecord['id'] as String);
          },
        )
        .subscribe();
  }
}
