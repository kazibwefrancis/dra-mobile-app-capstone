import 'dart:io';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../api/api_client.dart';
import '../constants/api_constants.dart';
import '../models/pickup.dart';
import '../models/common.dart';

class PickupService {
  final ApiClient _apiClient;
  final _uuid = const Uuid();

  PickupService(this._apiClient);

  Future<Pickup> requestDonation({
    required int donationId,
    required int orgId,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '${ApiConstants.donations}/$donationId/request',
      data: {
        'org_id': orgId,
        if (notes != null) 'notes': notes,
      },
    );

    return Pickup.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Pickup> getPickup(int id) async {
    final response = await _apiClient.get('${ApiConstants.pickups}/$id');
    return Pickup.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<Pickup>> listPickups({
    String? status,
    int? donationId,
  }) async {
    final queryParams = <String, dynamic>{
      if (status != null) 'status': status,
      if (donationId != null) 'donation_id': donationId,
    };

    final response = await _apiClient.get(
      ApiConstants.pickups,
      queryParameters: queryParams,
    );

    final data = response.data as Map<String, dynamic>;
    final pickupsList = data['data'] as List;
    return pickupsList.map((json) => Pickup.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<Pickup> updatePickupStatus({
    required int pickupId,
    required String status,
    File? photo,
    String? staffName,
    String? notes,
  }) async {
    final clientId = _uuid.v4();

    FormData formData;
    if (photo != null) {
      formData = FormData.fromMap({
        'status': status,
        'client_id': clientId,
        'photo': await MultipartFile.fromFile(
          photo.path,
          filename: photo.path.split('/').last,
        ),
        if (staffName != null) 'staff_name': staffName,
        if (notes != null) 'notes': notes,
      });
    } else {
      formData = FormData.fromMap({
        'status': status,
        'client_id': clientId,
        if (staffName != null) 'staff_name': staffName,
        if (notes != null) 'notes': notes,
      });
    }

    final response = await _apiClient.postMultipart(
      '${ApiConstants.pickups}/$pickupId/status',
      formData: formData,
    );

    return Pickup.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> sendLocationUpdate({
    required int pickupId,
    required LocationData location,
    double? bearing,
    double? speed,
  }) async {
    await _apiClient.post(
      '${ApiConstants.pickups}/$pickupId/location',
      data: {
        'lat': location.lat,
        'lng': location.lng,
        'timestamp': DateTime.now().toIso8601String(),
        if (bearing != null) 'bearing': bearing,
        if (speed != null) 'speed': speed,
      },
    );
  }

  Future<Pickup> assignDriver({
    required int pickupId,
    required int driverId,
  }) async {
    final response = await _apiClient.post(
      '${ApiConstants.pickups}/$pickupId/assign',
      data: {'driver_id': driverId},
    );

    return Pickup.fromJson(response.data as Map<String, dynamic>);
  }
}
