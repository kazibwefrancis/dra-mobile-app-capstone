import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/donation_provider.dart';
import '../../core/constants/enums.dart';
import '../../core/models/organization.dart';
import '../../core/services/organization_service.dart';

class CreateDonationScreenEnhanced extends StatefulWidget {
  const CreateDonationScreenEnhanced({Key? key}) : super(key: key);

  @override
  State<CreateDonationScreenEnhanced> createState() =>
      _CreateDonationScreenEnhancedState();
}

class _CreateDonationScreenEnhancedState
    extends State<CreateDonationScreenEnhanced> {
  final PageController _pageController = PageController();
  final GlobalKey<FormState> _formKey1 = GlobalKey<FormState>();
  final GlobalKey<FormState> _formKey2 = GlobalKey<FormState>();
  final OrganizationService _organizationService = OrganizationService();

  int _currentStep = 0;
  bool _isSubmitting = false;

  // Step 1: Food Details
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  String? _foodCategory;
  DateTime? _expiryDate;
  StorageCondition? _storageCondition;
  List<File> _photos = [];

  // Step 2: Pickup Info (auto-filled from user profile)
  final TextEditingController _donorNameController = TextEditingController();
  final TextEditingController _donorEmailController = TextEditingController();
  final TextEditingController _contactPhoneController = TextEditingController();
  final TextEditingController _pickupAddressController =
      TextEditingController();
  final TextEditingController _destinationAddressController =
      TextEditingController();
  TimeOfDay? _pickupTimeFrom;
  TimeOfDay? _pickupTimeTo;

  // New fields for tracking
  Organization? _selectedOrganization;
  String? _deliveryMethod;
  final TextEditingController _deliveryPersonNameController =
      TextEditingController();
  final TextEditingController _deliveryPersonPhoneController =
      TextEditingController();
  List<Organization> _organizations = [];
  bool _loadingOrganizations = false;

  final List<String> _foodCategories = [
    'Fresh Produce',
    'Cooked Meals',
    'Packaged Food',
    'Dairy Products',
    'Bakery Items',
    'Beverages',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadOrganizations();

    // Auto-fill user details from profile after frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      print('DEBUG: AuthProvider user: ${authProvider.user?.name}');
      if (authProvider.user != null) {
        _donorNameController.text = authProvider.user!.name;
        _donorEmailController.text = authProvider.user!.email;
        if (authProvider.user!.phone != null &&
            authProvider.user!.phone!.isNotEmpty) {
          _contactPhoneController.text = authProvider.user!.phone!;
        }
        print(
          'DEBUG: Auto-filled name: ${_donorNameController.text}, email: ${_donorEmailController.text}, phone: ${_contactPhoneController.text}',
        );
      } else {
        print('DEBUG: No user found in AuthProvider');
      }
    });
  }

  Future<void> _loadOrganizations() async {
    print('DEBUG: Starting to load organizations...');
    setState(() => _loadingOrganizations = true);
    try {
      final orgs = await _organizationService.fetchOrganizations();
      print('DEBUG: Loaded ${orgs.length} organizations');
      setState(() {
        _organizations = orgs;
        _loadingOrganizations = false;
      });

      if (orgs.isEmpty) {
        print('WARNING: No organizations found in database');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No organizations found. Please contact support.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      print('ERROR: Failed to load organizations: $e');
      setState(() => _loadingOrganizations = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load organizations: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _quantityController.dispose();
    _donorNameController.dispose();
    _donorEmailController.dispose();
    _contactPhoneController.dispose();
    _pickupAddressController.dispose();
    _destinationAddressController.dispose();
    _deliveryPersonNameController.dispose();
    _deliveryPersonPhoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo upload not available on web'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage();

    if (images.isNotEmpty) {
      setState(() {
        _photos = images.map((xfile) => File(xfile.path)).toList();
      });
    }
  }

  Future<void> _pickExpiryDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF4DB8AC),
              onPrimary: Colors.white,
              onSurface: Color(0xFF2D3142),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _pickTime(bool isFrom) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF4DB8AC),
              onPrimary: Colors.white,
              onSurface: Color(0xFF2D3142),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _pickupTimeFrom = picked;
        } else {
          _pickupTimeTo = picked;
        }
      });
    }
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (_formKey1.currentState!.validate()) {
        setState(() => _currentStep = 1);
        _pageController.animateToPage(
          1,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    } else if (_currentStep == 1) {
      if (_formKey2.currentState!.validate()) {
        // Check organization and delivery method
        if (_selectedOrganization == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please select a destination organization'),
              backgroundColor: Color(0xFFE74C3C),
            ),
          );
          return;
        }
        if (_deliveryMethod == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please select a delivery method'),
              backgroundColor: Color(0xFFE74C3C),
            ),
          );
          return;
        }
        setState(() => _currentStep = 2);
        _pageController.animateToPage(
          2,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submitDonation() async {
    setState(() => _isSubmitting = true);

    try {
      // Get current location - in production, use actual location
      final double lat = 0.3163; // Kampala default
      final double lng = 32.5822;

      final now = DateTime.now();
      final pickupFrom = DateTime(
        now.year,
        now.month,
        now.day,
        _pickupTimeFrom?.hour ?? 9,
        _pickupTimeFrom?.minute ?? 0,
      );
      final pickupTo = DateTime(
        now.year,
        now.month,
        now.day,
        _pickupTimeTo?.hour ?? 17,
        _pickupTimeTo?.minute ?? 0,
      );

      final success = await context.read<DonationProvider>().createDonation(
        title: _titleController.text,
        description: _descriptionController.text,
        quantityEstKg: double.parse(_quantityController.text),
        storageCondition: _storageCondition!,
        pickupFrom: pickupFrom,
        pickupTo: pickupTo,
        latitude: lat,
        longitude: lng,
        photos: _photos,
        foodCategory: _foodCategory,
        expiryDate: _expiryDate,
        donorPhone: _contactPhoneController.text,
        pickupAddress: _pickupAddressController.text,
        destinationAddress: _destinationAddressController.text.isNotEmpty
            ? _destinationAddressController.text
            : null,
        destinationOrganizationId: _selectedOrganization?.id,
        deliveryMethod: _deliveryMethod,
        deliveryPersonName: _deliveryPersonNameController.text.isNotEmpty
            ? _deliveryPersonNameController.text
            : null,
        deliveryPersonPhone: _deliveryPersonPhoneController.text.isNotEmpty
            ? _deliveryPersonPhoneController.text
            : null,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Donation created successfully!'),
            backgroundColor: Color(0xFF8BC34A),
          ),
        );
        Navigator.pop(context);
      } else {
        throw Exception('Failed to create donation');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: const Color(0xFFE74C3C),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isDonorIndividual =
        authProvider.user?.role == UserRole.donorIndividual;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFF4DB8AC),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'New Donation',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          // Progress Indicator
          _buildProgressIndicator(),

          // Steps Content
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1FoodDetails(),
                _buildStep2PickupInfo(isDonorIndividual),
                _buildStep3Review(),
              ],
            ),
          ),

          // Bottom Navigation
          _buildBottomNavigation(),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      color: Colors.white,
      child: Row(
        children: List.generate(3, (index) {
          final isActive = index <= _currentStep;
          final isCompleted = index < _currentStep;

          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF4DB8AC)
                          : Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (index < 2) const SizedBox(width: 8),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStep1FoodDetails() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Step 1: Food Details',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3142),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tell us about the food you\'re donating',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            // Food Category Dropdown
            DropdownButtonFormField<String>(
              value: _foodCategory,
              decoration: InputDecoration(
                labelText: 'Food Category *',
                prefixIcon: const Icon(
                  Icons.category,
                  color: Color(0xFF4DB8AC),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
              items: _foodCategories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
              onChanged: (value) => setState(() => _foodCategory = value),
              validator: (value) =>
                  value == null ? 'Please select a category' : null,
            ),
            const SizedBox(height: 16),

            // Title
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Food Title *',
                hintText: 'e.g., Fresh Vegetables Mix',
                prefixIcon: const Icon(Icons.title, color: Color(0xFF4DB8AC)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Please enter a title' : null,
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Description *',
                hintText: 'Describe the food items...',
                prefixIcon: const Icon(
                  Icons.description,
                  color: Color(0xFF4DB8AC),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Please enter a description' : null,
            ),
            const SizedBox(height: 16),

            // Quantity
            TextFormField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Quantity (kg) *',
                hintText: '0',
                prefixIcon: const Icon(Icons.scale, color: Color(0xFF4DB8AC)),
                suffixText: 'kg',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
              validator: (value) {
                if (value?.isEmpty ?? true) return 'Please enter quantity';
                if (double.tryParse(value!) == null) return 'Invalid number';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Storage Condition
            DropdownButtonFormField<StorageCondition>(
              value: _storageCondition,
              decoration: InputDecoration(
                labelText: 'Storage Condition *',
                prefixIcon: const Icon(Icons.ac_unit, color: Color(0xFF4DB8AC)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
              items: StorageCondition.values.map((condition) {
                return DropdownMenuItem(
                  value: condition,
                  child: Text(condition.value),
                );
              }).toList(),
              onChanged: (value) => setState(() => _storageCondition = value),
              validator: (value) =>
                  value == null ? 'Please select storage condition' : null,
            ),
            const SizedBox(height: 16),

            // Expiry Date
            InkWell(
              onTap: _pickExpiryDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Expiry Date',
                  prefixIcon: const Icon(
                    Icons.calendar_today,
                    color: Color(0xFF4DB8AC),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF4DB8AC),
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  _expiryDate == null
                      ? 'Select expiry date'
                      : DateFormat('MMM dd, yyyy').format(_expiryDate!),
                  style: TextStyle(
                    color: _expiryDate == null
                        ? Colors.grey[600]
                        : Colors.black,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Photos
            if (!kIsWeb) ...[
              const Text(
                'Photos',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF2D3142),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickImages,
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _photos.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate,
                                size: 40,
                                color: Color(0xFF4DB8AC),
                              ),
                              SizedBox(height: 8),
                              Text('Tap to add photos'),
                            ],
                          ),
                        )
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.all(8),
                          itemCount: _photos.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  _photos[index],
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStep2PickupInfo(bool isDonorIndividual) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Step 2: Pickup Information',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3142),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Help us arrange the pickup',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            // Info box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF4DB8AC).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF4DB8AC).withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 20,
                    color: Color(0xFF4DB8AC),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your name and email are auto-filled from your profile',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Donor Name (auto-filled, read-only)
            TextFormField(
              controller: _donorNameController,
              readOnly: true,
              decoration: InputDecoration(
                labelText: isDonorIndividual
                    ? 'Your Name'
                    : 'Organization Name',
                prefixIcon: const Icon(Icons.person, color: Color(0xFF4DB8AC)),
                suffixIcon: const Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: Colors.grey,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Donor Email (auto-filled, read-only)
            TextFormField(
              controller: _donorEmailController,
              readOnly: true,
              decoration: InputDecoration(
                labelText: 'Email Address',
                prefixIcon: const Icon(Icons.email, color: Color(0xFF4DB8AC)),
                suffixIcon: const Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: Colors.grey,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Contact Phone (user must fill)
            TextFormField(
              controller: _contactPhoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Your Phone Number *',
                hintText: 'e.g., 0700123456',
                prefixIcon: const Icon(Icons.phone, color: Color(0xFF4DB8AC)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
              validator: (value) => value?.isEmpty ?? true
                  ? 'Please enter your phone number'
                  : null,
            ),
            const SizedBox(height: 16),

            // Pickup Address
            TextFormField(
              controller: _pickupAddressController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Pickup Address *',
                hintText: 'Enter full address',
                prefixIcon: const Icon(
                  Icons.location_on,
                  color: Color(0xFF4DB8AC),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
              validator: (value) =>
                  value?.isEmpty ?? true ? 'Please enter pickup address' : null,
            ),
            const SizedBox(height: 16),

            // Destination Address
            TextFormField(
              controller: _destinationAddressController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Destination (Optional)',
                hintText: 'Where should this go?',
                prefixIcon: const Icon(Icons.place, color: Color(0xFF4DB8AC)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4DB8AC),
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Organization Selector
            const Text(
              'Destination Organization *',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3142),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Select the orphanage or special needs center',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            _loadingOrganizations
                ? const Center(child: CircularProgressIndicator())
                : _organizations.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.orange[300]!),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.orange[50],
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber, color: Colors.orange[700]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'No organizations available. Please contact support.',
                            style: TextStyle(color: Colors.orange[900]),
                          ),
                        ),
                      ],
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonFormField<Organization>(
                      value: _selectedOrganization,
                      decoration: InputDecoration(
                        hintText:
                            'Select organization (${_organizations.length} available)',
                        prefixIcon: const Icon(
                          Icons.business,
                          color: Color(0xFF4DB8AC),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                      ),
                      items: _organizations.map((org) {
                        return DropdownMenuItem(
                          value: org,
                          child: Text(
                            '${org.name} - ${org.displayDistrict}',
                            style: const TextStyle(fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        );
                      }).toList(),
                      onChanged: (Organization? value) {
                        setState(() => _selectedOrganization = value);
                      },
                      validator: (value) => value == null
                          ? 'Please select a destination organization'
                          : null,
                      isExpanded: true,
                      menuMaxHeight: 400,
                    ),
                  ),
            const SizedBox(height: 24),

            // Delivery Method
            const Text(
              'Delivery Method *',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3142),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildDeliveryMethodChip(
                  'boda',
                  'Boda Boda',
                  Icons.two_wheeler,
                ),
                _buildDeliveryMethodChip(
                  'vehicle',
                  'Vehicle',
                  Icons.local_shipping,
                ),
                _buildDeliveryMethodChip(
                  'self_delivery',
                  'Self Delivery',
                  Icons.directions_walk,
                ),
                _buildDeliveryMethodChip(
                  'courier',
                  'Courier',
                  Icons.delivery_dining,
                ),
              ],
            ),
            if (_deliveryMethod != null &&
                _deliveryMethod != 'self_delivery') ...[
              const SizedBox(height: 24),
              const Text(
                'Delivery Person Details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF2D3142),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deliveryPersonNameController,
                decoration: InputDecoration(
                  labelText: 'Delivery Person Name (Optional)',
                  prefixIcon: const Icon(
                    Icons.person_outline,
                    color: Color(0xFF4DB8AC),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF4DB8AC),
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _deliveryPersonPhoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Delivery Person Phone (Optional)',
                  hintText: 'e.g., 0700123456',
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: Color(0xFF4DB8AC),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF4DB8AC),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Pickup Time Range
            const Text(
              'Pickup Time Window',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D3142),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickTime(true),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'From *',
                        prefixIcon: const Icon(
                          Icons.access_time,
                          color: Color(0xFF4DB8AC),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                      ),
                      child: Text(
                        _pickupTimeFrom == null
                            ? '9:00 AM'
                            : _pickupTimeFrom!.format(context),
                        style: TextStyle(
                          color: _pickupTimeFrom == null
                              ? Colors.grey[600]
                              : Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickTime(false),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'To *',
                        prefixIcon: const Icon(
                          Icons.access_time,
                          color: Color(0xFF4DB8AC),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                      ),
                      child: Text(
                        _pickupTimeTo == null
                            ? '5:00 PM'
                            : _pickupTimeTo!.format(context),
                        style: TextStyle(
                          color: _pickupTimeTo == null
                              ? Colors.grey[600]
                              : Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep3Review() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 3: Review & Submit',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D3142),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please review your donation details',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),

          // Review Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildReviewItem('Category', _foodCategory ?? 'N/A'),
                _buildReviewItem('Title', _titleController.text),
                _buildReviewItem('Description', _descriptionController.text),
                _buildReviewItem('Quantity', '${_quantityController.text} kg'),
                _buildReviewItem('Storage', _storageCondition?.value ?? 'N/A'),
                if (_expiryDate != null)
                  _buildReviewItem(
                    'Expiry Date',
                    DateFormat('MMM dd, yyyy').format(_expiryDate!),
                  ),
                const Divider(height: 24),
                _buildReviewItem('Donor Name', _donorNameController.text),
                _buildReviewItem('Email', _donorEmailController.text),
                _buildReviewItem('Phone', _contactPhoneController.text),
                _buildReviewItem(
                  'Pickup Address',
                  _pickupAddressController.text,
                ),
                if (_destinationAddressController.text.isNotEmpty)
                  _buildReviewItem(
                    'Destination',
                    _destinationAddressController.text,
                  ),
                _buildReviewItem(
                  'Pickup Window',
                  '${_pickupTimeFrom?.format(context) ?? "9:00 AM"} - ${_pickupTimeTo?.format(context) ?? "5:00 PM"}',
                ),
                const Divider(height: 24),
                if (_selectedOrganization != null) ...[
                  _buildReviewItem(
                    'Destination Organization',
                    _selectedOrganization!.name,
                  ),
                  _buildReviewItem(
                    'Organization Type',
                    _selectedOrganization!.typeDisplayName,
                  ),
                  _buildReviewItem(
                    'District',
                    _selectedOrganization!.displayDistrict,
                  ),
                ],
                if (_deliveryMethod != null)
                  _buildReviewItem(
                    'Delivery Method',
                    _deliveryMethod!
                        .split('_')
                        .map((e) => e[0].toUpperCase() + e.substring(1))
                        .join(' '),
                  ),
                if (_deliveryPersonNameController.text.isNotEmpty)
                  _buildReviewItem(
                    'Delivery Person',
                    _deliveryPersonNameController.text,
                  ),
                if (_deliveryPersonPhoneController.text.isNotEmpty)
                  _buildReviewItem(
                    'Delivery Phone',
                    _deliveryPersonPhoneController.text,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Info Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF8BC34A).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF8BC34A)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Color(0xFF8BC34A)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your donation will be visible to registered receivers in your area.',
                    style: TextStyle(fontSize: 13, color: Colors.grey[800]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryMethodChip(String method, String label, IconData icon) {
    final isSelected = _deliveryMethod == method;
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 18,
            color: isSelected ? Colors.white : const Color(0xFF4DB8AC),
          ),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _deliveryMethod = selected ? method : null;
        });
      },
      selectedColor: const Color(0xFF4DB8AC),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : const Color(0xFF2D3142),
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? const Color(0xFF4DB8AC) : Colors.grey[300]!,
        width: 1.5,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }

  Widget _buildReviewItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D3142),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _isSubmitting ? null : _previousStep,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Color(0xFF4DB8AC)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Back',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4DB8AC),
                  ),
                ),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 12),
          Expanded(
            flex: _currentStep == 0 ? 1 : 2,
            child: ElevatedButton(
              onPressed: _isSubmitting
                  ? null
                  : _currentStep < 2
                  ? _nextStep
                  : _submitDonation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8BC34A),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      _currentStep < 2 ? 'Next' : 'Submit Donation',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
