import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/pickup.dart';
import '../models/common.dart';
import '../services/supabase_pickup_service.dart';
import '../constants/enums.dart';

enum PickupListState { initial, loading, loaded, error }

class PickupProvider with ChangeNotifier {
  final SupabasePickupService _pickupService;

  PickupProvider(this._pickupService);

  PickupListState _state = PickupListState.initial;
  List<Pickup> _pickups = [];
  Pickup? _selectedPickup;
  String? _errorMessage;

  PickupListState get state => _state;
  List<Pickup> get pickups => _pickups;
  Pickup? get selectedPickup => _selectedPickup;
  String? get errorMessage => _errorMessage;

  Future<void> loadPickups({String? status}) async {
    _state = PickupListState.loading;
    notifyListeners();

    try {
      _pickups = await _pickupService.listPickups(status: status);
      _state = PickupListState.loaded;
    } catch (e) {
      _state = PickupListState.error;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<bool> requestDonation({
    required String donationId,
  }) async {
    try {
      final pickup = await _pickupService.requestDonation(donationId);
      _pickups.insert(0, pickup);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> selectPickup(String id) async {
    try {
      _selectedPickup = await _pickupService.getPickup(id);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> updatePickupStatus({
    required String pickupId,
    required PickupStatus status,
    File? photo,
    String? staffName,
    String? notes,
  }) async {
    try {
      final pickup = await _pickupService.updatePickupStatus(
        pickupId: pickupId,
        status: status,
        photo: photo,
        staffName: staffName,
        notes: notes,
      );

      // Update in list
      final index = _pickups.indexWhere((p) => p.id == pickupId);
      if (index != -1) {
        _pickups[index] = pickup;
      }

      if (_selectedPickup?.id == pickupId) {
        _selectedPickup = pickup;
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> sendLocationUpdate({
    required String pickupId,
    required LocationData location,
    double? bearing,
    double? speed,
  }) async {
    try {
      await _pickupService.sendLocationUpdate(
        pickupId: pickupId,
        latitude: location.latitude,
        longitude: location.longitude,
        bearing: bearing,
        speed: speed,
      );
    } catch (e) {
      // Silently fail location updates
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
