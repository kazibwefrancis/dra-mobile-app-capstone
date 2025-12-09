import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/pickup.dart';
import '../constants/enums.dart';
import '../constants/supabase_constants.dart';

class SupabasePickupService {
  final SupabaseClient _supabase;
  final _uuid = const Uuid();

  SupabasePickupService(this._supabase);

  Future<List<Pickup>> getMyPickups() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      // Get user's organization
      final orgResponse = await _supabase
          .from(SupabaseConstants.organizationsTable)
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (orgResponse == null) {
        return [];
      }

      final orgId = orgResponse['id'] as String;

      final response = await _supabase
          .from(SupabaseConstants.pickupsTable)
          .select('*, donation:donation_id(*)')
          .eq('org_id', orgId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Pickup.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch pickups: $e');
    }
  }

  Future<List<Pickup>> listPickups({String? status}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      // Get user's organization
      final orgResponse = await _supabase
          .from(SupabaseConstants.organizationsTable)
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (orgResponse == null) {
        return [];
      }

      final orgId = orgResponse['id'] as String;

      var query = _supabase
          .from(SupabaseConstants.pickupsTable)
          .select('*, donation:donation_id(*)')
          .eq('org_id', orgId);

      if (status != null) {
        query = query.eq('status', status);
      }

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((json) => Pickup.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to list pickups: $e');
    }
  }

  Future<Pickup> getPickup(String id) async {
    try {
      final response = await _supabase
          .from(SupabaseConstants.pickupsTable)
          .select('*, donation:donation_id(*)')
          .eq('id', id)
          .single();

      return Pickup.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch pickup: $e');
    }
  }

  Future<Pickup> requestDonation(String donationId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      // Get user's organization
      final orgResponse = await _supabase
          .from(SupabaseConstants.organizationsTable)
          .select('id')
          .eq('user_id', userId)
          .single();

      final orgId = orgResponse['id'] as String;

      // Create pickup request
      final response = await _supabase
          .from(SupabaseConstants.pickupsTable)
          .insert({
            'donation_id': donationId,
            'org_id': orgId,
            'status': 'pending',
            'client_id': _uuid.v4(),
          })
          .select('*, donation:donation_id(*)')
          .single();

      // Update donation status
      await _supabase
          .from(SupabaseConstants.donationsTable)
          .update({
            'status': 'requested',
            'receiver_id': userId,
          })
          .eq('id', donationId);

      return Pickup.fromJson(response);
    } catch (e) {
      throw Exception('Failed to request donation: $e');
    }
  }

  Future<Pickup> updatePickupStatus({
    required String pickupId,
    required PickupStatus status,
    File? photo,
    String? staffName,
    String? notes,
  }) async {
    try {
      final updates = <String, dynamic>{
        'status': status.value,
      };

      if (photo != null) {
        final photoUrl = await _uploadPhoto(photo, 'pickup_${_uuid.v4()}');
        if (status == PickupStatus.picked) {
          updates['pickup_photo_url'] = photoUrl;
          updates['pickup_time'] = DateTime.now().toIso8601String();
          if (staffName != null) updates['pickup_staff_name'] = staffName;
        } else if (status == PickupStatus.delivered) {
          updates['delivery_photo_url'] = photoUrl;
          updates['delivery_time'] = DateTime.now().toIso8601String();
          if (staffName != null) updates['delivery_staff_name'] = staffName;
        }
      }

      if (notes != null) {
        updates['notes'] = notes;
      }

      final response = await _supabase
          .from(SupabaseConstants.pickupsTable)
          .update(updates)
          .eq('id', pickupId)
          .select('*, donation:donation_id(*)')
          .single();

      // Update donation status if delivered
      if (status == PickupStatus.delivered) {
        final pickup = Pickup.fromJson(response);
        await _supabase
            .from(SupabaseConstants.donationsTable)
            .update({'status': 'completed'})
            .eq('id', pickup.donationId);
      }

      return Pickup.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update pickup status: $e');
    }
  }

  Future<void> sendLocationUpdate({
    required String pickupId,
    required double latitude,
    required double longitude,
    double? bearing,
    double? speed,
  }) async {
    try {
      await _supabase
          .from(SupabaseConstants.pickupsTable)
          .update({
            'driver_latitude': latitude,
            'driver_longitude': longitude,
            'driver_location': 'POINT($longitude $latitude)',
            if (bearing != null) 'driver_bearing': bearing,
            if (speed != null) 'driver_speed': speed,
            'location_updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', pickupId);
    } catch (e) {
      throw Exception('Failed to send location update: $e');
    }
  }

  Future<Pickup> assignDriver({
    required String pickupId,
    required String driverId,
  }) async {
    try {
      final response = await _supabase
          .from(SupabaseConstants.pickupsTable)
          .update({
            'driver_id': driverId,
            'status': 'assigned',
          })
          .eq('id', pickupId)
          .select('*, donation:donation_id(*)')
          .single();

      return Pickup.fromJson(response);
    } catch (e) {
      throw Exception('Failed to assign driver: $e');
    }
  }

  Future<String> _uploadPhoto(File photo, String fileName) async {
    try {
      final bytes = await photo.readAsBytes();
      final filePath = '$fileName.jpg';

      await _supabase.storage
          .from(SupabaseConstants.pickupPhotosBucket)
          .uploadBinary(filePath, bytes);

      return _supabase.storage
          .from(SupabaseConstants.pickupPhotosBucket)
          .getPublicUrl(filePath);
    } catch (e) {
      throw Exception('Failed to upload photo: $e');
    }
  }

  // Realtime subscription for pickup updates
  RealtimeChannel subscribeToPickup(
    String pickupId, {
    required Function(Pickup) onUpdate,
  }) {
    return _supabase
        .channel('pickup_$pickupId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: SupabaseConstants.pickupsTable,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: pickupId,
          ),
          callback: (payload) {
            final pickup = Pickup.fromJson(payload.newRecord);
            onUpdate(pickup);
          },
        )
        .subscribe();
  }
}
