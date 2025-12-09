import 'dart:io';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../api/api_client.dart';
import '../constants/api_constants.dart';
import '../models/donation.dart';

class DonationService {
  final ApiClient _apiClient;
  final _uuid = const Uuid();

  DonationService(this._apiClient);

  Future<Donation> createDonation({
    required String title,
    required String description,
    required double quantityEstKg,
    required String storageCondition,
    required DateTime pickupFrom,
    required DateTime pickupTo,
    required double lat,
    required double lng,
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
    final clientId = _uuid.v4();

    // Upload photos first
    final photoUrls = <String>[];
    for (final photo in photos) {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          photo.path,
          filename: photo.path.split('/').last,
        ),
      });
      
      final response = await _apiClient.postMultipart(
        ApiConstants.uploads,
        formData: formData,
      );
      photoUrls.add(response.data['url'] as String);
    }

    // Create donation
    final formData = FormData.fromMap({
      'client_id': clientId,
      'title': title,
      'description': description,
      'quantity_est_kg': quantityEstKg,
      'storage_condition': storageCondition,
      'pickup_from': pickupFrom.toIso8601String(),
      'pickup_to': pickupTo.toIso8601String(),
      'lat': lat,
      'lng': lng,
      'visibility': visibility,
      'photos': photoUrls,
      if (foodCategory != null) 'food_category': foodCategory,
      if (expiryDate != null) 'expiry_date': expiryDate.toIso8601String(),
      if (donorPhone != null) 'donor_phone': donorPhone,
      if (pickupAddress != null) 'pickup_address': pickupAddress,
      if (destinationAddress != null) 'destination_address': destinationAddress,
      if (destinationOrganizationId != null) 'destination_organization_id': destinationOrganizationId,
      if (deliveryMethod != null) 'delivery_method': deliveryMethod,
      if (deliveryPersonName != null) 'delivery_person_name': deliveryPersonName,
      if (deliveryPersonPhone != null) 'delivery_person_phone': deliveryPersonPhone,
    });

    final response = await _apiClient.postMultipart(
      ApiConstants.donations,
      formData: formData,
    );

    return Donation.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<Donation>> listDonations({
    int page = 1,
    int perPage = 20,
    double? lat,
    double? lng,
    double? radiusKm,
    String? status,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (radiusKm != null) 'radius_km': radiusKm,
      if (status != null) 'filter': 'status:$status',
    };

    final response = await _apiClient.get(
      ApiConstants.donations,
      queryParameters: queryParams,
    );

    final data = response.data as Map<String, dynamic>;
    final donationsList = data['data'] as List;
    return donationsList.map((json) => Donation.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<Donation> getDonation(int id) async {
    final response = await _apiClient.get('${ApiConstants.donations}/$id');
    return Donation.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> cancelDonation(int id) async {
    await _apiClient.delete('${ApiConstants.donations}/$id');
  }

  Future<List<Donation>> getMyDonations() async {
    final response = await _apiClient.get(
      ApiConstants.donations,
      queryParameters: {'filter': 'mine'},
    );

    final data = response.data as Map<String, dynamic>;
    final donationsList = data['data'] as List;
    return donationsList.map((json) => Donation.fromJson(json as Map<String, dynamic>)).toList();
  }
}
