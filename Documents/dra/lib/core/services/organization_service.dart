import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/organization.dart';

class OrganizationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch all organizations (verified and unverified)
  Future<List<Organization>> fetchOrganizations({
    String? type,
    String? district,
    String? region,
    bool? verifiedOnly,
  }) async {
    try {
      var query = _supabase
          .from('organizations')
          .select();

      // Apply filters
      if (verifiedOnly == true) {
        query = query.eq('is_verified', true);
      }
      
      if (type != null) {
        query = query.eq('type', type);
      }
      if (district != null) {
        query = query.eq('district', district);
      }
      if (region != null) {
        query = query.eq('region', region);
      }

      // Apply ordering and execute
      final response = await query.order('name', ascending: true);
      
      final organizations = (response as List)
          .map((json) => Organization.fromJson(json as Map<String, dynamic>))
          .toList();
      
      print('DEBUG: Fetched ${organizations.length} organizations');
      if (organizations.isNotEmpty) {
        print('DEBUG: First org: ${organizations.first.name}, verified: ${organizations.first.isVerified}');
      }
      
      return organizations;
    } catch (e) {
      print('ERROR: Failed to fetch organizations: $e');
      throw Exception('Failed to fetch organizations: $e');
    }
  }

  /// Fetch a single organization by ID
  Future<Organization?> fetchOrganizationById(String id) async {
    try {
      final response = await _supabase
          .from('organizations')
          .select()
          .eq('id', id)
          .single();

      return Organization.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      return null;
    }
  }

  /// Search organizations by name
  Future<List<Organization>> searchOrganizations(String query) async {
    try {
      final response = await _supabase
          .from('organizations')
          .select()
          .eq('is_verified', true)
          .ilike('name', '%$query%')
          .order('name', ascending: true)
          .limit(20);

      return (response as List)
          .map((json) => Organization.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to search organizations: $e');
    }
  }

  /// Get list of unique districts
  Future<List<String>> getDistricts() async {
    try {
      final response = await _supabase
          .from('organizations')
          .select('district')
          .eq('is_verified', true);

      final districts = (response as List)
          .map((e) => e['district'] as String)
          .toSet()
          .toList();
      
      districts.sort();
      return districts;
    } catch (e) {
      return [];
    }
  }

  /// Get list of unique regions
  Future<List<String>> getRegions() async {
    return ['Central', 'Eastern', 'Northern', 'Western'];
  }

  /// Get organization types
  List<Map<String, String>> getOrganizationTypes() {
    return [
      {'value': 'orphanage', 'label': 'Orphanage'},
      {'value': 'special_needs', 'label': 'Special Needs Center'},
      {'value': 'children_home', 'label': 'Children Home'},
      {'value': 'rehabilitation_center', 'label': 'Rehabilitation Center'},
    ];
  }
}
