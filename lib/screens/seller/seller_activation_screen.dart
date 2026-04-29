import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';

class SellerActivationScreen extends StatefulWidget {
  const SellerActivationScreen({super.key});

  @override
  State<SellerActivationScreen> createState() => _SellerActivationScreenState();
}

class _SellerActivationScreenState extends State<SellerActivationScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  // personal info
  final _phoneController   = TextEditingController();
  final _wilayaController  = TextEditingController();
  final _addressController = TextEditingController();
  final _bioController     = TextEditingController();

  // store info
  final _storeNameController   = TextEditingController();
  final _storeDescController   = TextEditingController();
  final _storeCityController   = TextEditingController();
  final _storeWilayaController = TextEditingController();
  final _ccpController         = TextEditingController();

  XFile? _logoImage;
  XFile? _idDocumentImage;

  bool _loading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _wilayaController.dispose();
    _addressController.dispose();
    _bioController.dispose();
    _storeNameController.dispose();
    _storeDescController.dispose();
    _storeCityController.dispose();
    _storeWilayaController.dispose();
    _ccpController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // ── navigation ─────────────────────────────────────────────────────────────
  void _nextPage() {
    if (_phoneController.text.trim().isEmpty ||
        _wilayaController.text.trim().isEmpty ||
        _addressController.text.trim().isEmpty) {
      _showSnack('Please fill in all required fields.');
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _prevPage() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  // ── submit ─────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (_storeNameController.text.trim().isEmpty ||
        _storeCityController.text.trim().isEmpty ||
        _storeWilayaController.text.trim().isEmpty) {
      _showSnack('Please fill in all store fields.');
      return;
    }

    setState(() => _loading = true);

    try {
      final token = await AuthService.getAccessToken();

      final url = '${AuthService.baseUrl}/activate-seller/';

      final request = http.MultipartRequest('POST', Uri.parse(url));
      request.headers['Authorization'] = 'Bearer $token';
      
      request.fields['phone'] = _phoneController.text.trim();
      request.fields['wilaya'] = _wilayaController.text.trim();
      request.fields['address'] = _addressController.text.trim();
      request.fields['bio'] = _bioController.text.trim();
      request.fields['store_name'] = _storeNameController.text.trim();
      request.fields['store_description'] = _storeDescController.text.trim();
      request.fields['store_city'] = _storeCityController.text.trim();
      request.fields['store_wilaya'] = _storeWilayaController.text.trim();
      request.fields['ccp'] = _ccpController.text.trim();
      
      if (_logoImage != null) {
        if (kIsWeb) {
          final bytes = await _logoImage!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('logo', bytes, filename: _logoImage!.name));
        } else {
          request.files.add(await http.MultipartFile.fromPath('logo', _logoImage!.path));
        }
      }
      if (_idDocumentImage != null) {
        if (kIsWeb) {
          final bytes = await _idDocumentImage!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('id_document', bytes, filename: _idDocumentImage!.name));
        } else {
          request.files.add(await http.MultipartFile.fromPath('id_document', _idDocumentImage!.path));
        }
      }

      final resClient = await request.send();
      final resBody = await resClient.stream.bytesToString();

      if (!mounted) return;

      if (resClient.statusCode == 201) {
        // refresh local user so is_activated=true is reflected everywhere
        await context.read<AuthProvider>().restoreSession();

        _showSnack('🎉 Seller account activated!', color: Colors.green);
        Navigator.of(context).pushReplacementNamed('/main');
      } else {
        final body  = jsonDecode(resBody) as Map<String, dynamic>;
        final error = body['detail'] ?? body.toString();
        _showSnack(error, color: Colors.red);
      }
    } catch (e) {
      _showSnack('Error: $e', color: Colors.red);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:         Text(msg),
        backgroundColor: color,
      ),
    );
  }

  // ── build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:           const Text('Become a Seller'),
        backgroundColor: Colors.transparent,
        elevation:       0,
        leading: IconButton(
          icon:      const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // ── step progress ───────────────────────────────────────────────
          _StepProgress(currentPage: _currentPage),

          // ── pages ───────────────────────────────────────────────────────
          Expanded(
            child: PageView(
              controller: _pageController,
              physics:    const NeverScrollableScrollPhysics(),
              onPageChanged: (i) => setState(() => _currentPage = i),
              children: [
                _PersonalInfoPage(
                  phoneController:   _phoneController,
                  wilayaController:  _wilayaController,
                  addressController: _addressController,
                  bioController:     _bioController,
                  idDocumentImage:   _idDocumentImage,
                  onPickIdDocument:  () async {
                    final picker = ImagePicker();
                    final image = await picker.pickImage(source: ImageSource.gallery);
                    if (image != null) setState(() => _idDocumentImage = image);
                  },
                ),
                _StoreInfoPage(
                  nameController:   _storeNameController,
                  descController:   _storeDescController,
                  cityController:   _storeCityController,
                  wilayaController: _storeWilayaController,
                  ccpController:    _ccpController,
                  logoImage:        _logoImage,
                  onPickLogo:       () async {
                    final picker = ImagePicker();
                    final image = await picker.pickImage(source: ImageSource.gallery);
                    if (image != null) setState(() => _logoImage = image);
                  },
                ),
              ],
            ),
          ),

          // ── buttons ─────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                if (_currentPage > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loading ? null : _prevPage,
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _loading
                        ? null
                        : (_currentPage == 0 ? _nextPage : _submit),
                    child: _loading
                        ? const SizedBox(
                      height: 20,
                      width:  20,
                      child:  CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Text(
                      _currentPage == 0
                          ? 'Next'
                          : 'Activate Seller Account',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── step progress bar ─────────────────────────────────────────────────────────
class _StepProgress extends StatelessWidget {
  final int currentPage;
  const _StepProgress({required this.currentPage});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Row(
            children: [
              _StepDot(active: currentPage == 0, done: currentPage > 0, label: '1'),
              Expanded(
                child: Divider(
                  color:     currentPage > 0 ? AppTheme.primaryColor : Colors.grey.shade300,
                  thickness: 2,
                ),
              ),
              _StepDot(active: currentPage == 1, done: false, label: '2'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Personal Info',
                style: TextStyle(
                  fontSize:   12,
                  color:      currentPage == 0 ? AppTheme.primaryColor : AppTheme.textSecondary,
                  fontWeight: currentPage == 0 ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              Text(
                'Store Info',
                style: TextStyle(
                  fontSize:   12,
                  color:      currentPage == 1 ? AppTheme.primaryColor : AppTheme.textSecondary,
                  fontWeight: currentPage == 1 ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Page 1: personal info ─────────────────────────────────────────────────────
class _PersonalInfoPage extends StatelessWidget {
  final TextEditingController phoneController;
  final TextEditingController wilayaController;
  final TextEditingController addressController;
  final TextEditingController bioController;
  final XFile? idDocumentImage;
  final VoidCallback onPickIdDocument;

  const _PersonalInfoPage({
    required this.phoneController,
    required this.wilayaController,
    required this.addressController,
    required this.bioController,
    required this.idDocumentImage,
    required this.onPickIdDocument,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text(
            'Personal Information',
            style: TextStyle(
              fontSize:   22,
              fontWeight: FontWeight.bold,
              color:      AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'This info will appear on your seller profile',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          _Field(
            controller: phoneController,
            label:      'Phone Number *',
            icon:       Icons.phone_outlined,
            keyboard:   TextInputType.phone,
          ),
          const SizedBox(height: 16),
          _Field(
            controller: wilayaController,
            label:      'Wilaya *',
            icon:       Icons.location_city_outlined,
          ),
          const SizedBox(height: 16),
          _Field(
            controller: addressController,
            label:      'Address *',
            icon:       Icons.home_outlined,
            maxLines:   2,
          ),
          const SizedBox(height: 16),
          _Field(
            controller: bioController,
            label:      'Bio (optional)',
            icon:       Icons.info_outline,
            maxLines:   3,
          ),
          const SizedBox(height: 16),
          const Text(
            'ID Document (optional)',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _ImagePickerBox(
            image: idDocumentImage,
            label: 'Tap to upload Identity Document',
            onTap: onPickIdDocument,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Page 2: store info ────────────────────────────────────────────────────────
class _StoreInfoPage extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController descController;
  final TextEditingController cityController;
  final TextEditingController wilayaController;
  final TextEditingController ccpController;
  final XFile? logoImage;
  final VoidCallback onPickLogo;

  const _StoreInfoPage({
    required this.nameController,
    required this.descController,
    required this.cityController,
    required this.wilayaController,
    required this.ccpController,
    required this.logoImage,
    required this.onPickLogo,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text(
            'Store Information',
            style: TextStyle(
              fontSize:   22,
              fontWeight: FontWeight.bold,
              color:      AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Set up your store — you can update this later',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          _Field(
            controller: nameController,
            label:      'Store Name *',
            icon:       Icons.store_outlined,
          ),
          const SizedBox(height: 16),
          _Field(
            controller: descController,
            label:      'Store Description',
            icon:       Icons.description_outlined,
            maxLines:   3,
          ),
          const SizedBox(height: 16),
          _Field(
            controller: wilayaController,
            label:      'Wilaya *',
            icon:       Icons.location_city_outlined,
          ),
          const SizedBox(height: 16),
          _Field(
            controller: cityController,
            label:      'City *',
            icon:       Icons.location_on_outlined,
          ),
          const SizedBox(height: 16),
          _Field(
            controller: ccpController,
            label:      'CCP Account Number',
            icon:       Icons.account_balance_outlined,
            keyboard:   TextInputType.number,
          ),
          const SizedBox(height: 16),
          const Text(
            'Store Logo (optional)',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _ImagePickerBox(
            image: logoImage,
            label: 'Tap to upload Store Logo',
            onTap: onPickLogo,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _ImagePickerBox extends StatelessWidget {
  final XFile? image;
  final String label;
  final VoidCallback onTap;

  const _ImagePickerBox({required this.image, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: image != null ? AppTheme.primaryColor.withAlpha(26) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: image != null ? AppTheme.primaryColor : Colors.grey.shade300),
          ),
          child: image != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: kIsWeb 
                     ? Image.network(image!.path, fit: BoxFit.contain)
                     : Image.file(File(image!.path), fit: BoxFit.contain),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined, color: Colors.grey.shade400, size: 32),
                    const SizedBox(height: 8),
                    Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                  ],
                ),
        ),
      ),
    );
  }
}
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String                label;
  final IconData              icon;
  final TextInputType         keyboard;
  final int                   maxLines;

  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboard = TextInputType.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    // multiline fields must use TextInputType.multiline + TextInputAction.newline
    final effectiveKeyboard = maxLines > 1 ? TextInputType.multiline : keyboard;
    final effectiveAction   = maxLines > 1 ? TextInputAction.newline  : TextInputAction.next;

    return TextField(
      controller:         controller,
      keyboardType:       effectiveKeyboard,
      maxLines:           maxLines,
      textInputAction:    effectiveAction,
      decoration: InputDecoration(
        labelText:          label,
        prefixIcon:         Icon(icon),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}

// ── step dot ──────────────────────────────────────────────────────────────────
class _StepDot extends StatelessWidget {
  final bool   active;
  final bool   done;
  final String label;

  const _StepDot({
    required this.active,
    required this.done,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final filled = active || done;
    return Container(
      width:  32,
      height: 32,
      decoration: BoxDecoration(
        color: filled ? AppTheme.primaryColor : Colors.grey.shade300,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: done
            ? const Icon(Icons.check, color: Colors.white, size: 16)
            : Text(
          label,
          style: TextStyle(
            color:      filled ? Colors.white : Colors.grey,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}