import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/donation.dart';
import '../services/supabase_donation_service.dart';
import '../constants/enums.dart';

enum DonationListState { initial, loading, loaded, error }

class DonationProvider with ChangeNotifier {
  final SupabaseDonationService _donationService;

  DonationProvider(this._donationService);

  DonationListState _state = DonationListState.initial;
  List<Donation> _donations = [];
  List<Donation> _myDonations = [];
  List<Donation>? _userDonations;
  Donation? _selectedDonation;
  String? _errorMessage;

  DonationListState get state => _state;
  List<Donation> get donations => _donations;
  List<Donation> get myDonations => _myDonations;
  List<Donation>? get userDonations => _userDonations;
  Donation? get selectedDonation => _selectedDonation;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _state == DonationListState.loading;

  Future<void> loadDonations({
    double? latitude,
    double? longitude,
    double? radiusKm,
    DonationStatus? status,
  }) async {
    _state = DonationListState.loading;
    notifyListeners();

    try {
      _donations = await _donationService.getDonations(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
        status: status,
      );
      _state = DonationListState.loaded;
    } catch (e) {
      _state = DonationListState.error;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadMyDonations() async {
    try {
      _myDonations = await _donationService.getMyDonations();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadUserDonations({required String userId}) async {
    try {
      _userDonations = await _donationService.getUserDonations(userId);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> createDonation({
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
      final donation = await _donationService.createDonation(
        title: title,
        description: description,
        quantityEstKg: quantityEstKg,
        storageCondition: storageCondition,
        pickupFrom: pickupFrom,
        pickupTo: pickupTo,
        latitude: latitude,
        longitude: longitude,
        photos: photos,
        foodCategory: foodCategory,
        expiryDate: expiryDate,
        donorPhone: donorPhone,
        pickupAddress: pickupAddress,
        destinationAddress: destinationAddress,
        destinationOrganizationId: destinationOrganizationId,
        deliveryMethod: deliveryMethod,
        deliveryPersonName: deliveryPersonName,
        deliveryPersonPhone: deliveryPersonPhone,
        visibility: visibility,
      );

      _myDonations.insert(0, donation);
      _userDonations?.insert(0, donation);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> selectDonation(String id) async {
    try {
      _selectedDonation = await _donationService.getDonation(id);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> cancelDonation(String id) async {
    try {
      await _donationService.cancelDonation(id);
      _myDonations.removeWhere((d) => d.id == id);
      _donations.removeWhere((d) => d.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
