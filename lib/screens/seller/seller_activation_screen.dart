import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';


// ── Algerian Wilayas ──────────────────────────────────────────────────────────
const List<String> kWilayas = [
  'Adrar', 'Chlef', 'Laghouat', 'Oum El Bouaghi', 'Batna', 'Béjaïa',
  'Biskra', 'Béchar', 'Blida', 'Bouira', 'Tamanrasset', 'Tébessa',
  'Tlemcen', 'Tiaret', 'Tizi Ouzou', 'Alger', 'Djelfa', 'Jijel',
  'Sétif', 'Saïda', 'Skikda', 'Sidi Bel Abbès', 'Annaba', 'Guelma',
  'Constantine', 'Médéa', 'Mostaganem', 'M\'Sila', 'Mascara', 'Ouargla',
  'Oran', 'El Bayadh', 'Illizi', 'Bordj Bou Arréridj', 'Boumerdès',
  'El Tarf', 'Tindouf', 'Tissemsilt', 'El Oued', 'Khenchela',
  'Souk Ahras', 'Tipaza', 'Mila', 'Aïn Defla', 'Naâma', 'Aïn Témouchent',
  'Ghardaïa', 'Relizane', 'Timimoun', 'Bordj Badji Mokhtar',
  'Ouled Djellal', 'Béni Abbès', 'In Salah', 'In Guezzam',
  'Touggourt', 'Djanet', 'El M\'Ghair', 'El Meniaa',
];

// ── Theme constants ───────────────────────────────────────────────────────────
const _kPrimary    = Color(0xFF5B4FE8);
const _kPrimaryBg  = Color(0xFFF5F4FF);
const _kBg         = Color(0xFFF7F8FC);
const _kBorder     = Color(0xFFE5E7EB);
const _kText       = Color(0xFF111827);
const _kSubtext    = Color(0xFF6B7280);
const _kSuccess    = Color(0xFF10B981);

class SellerActivationScreen extends StatefulWidget {
  /// When coming from RegisterScreen as a seller, these credentials are passed
  /// so that account creation + activation happen together on final submit.
  final String? pendingUsername;
  final String? pendingEmail;
  final String? pendingPassword;

  const SellerActivationScreen({
    super.key,
    this.pendingUsername,
    this.pendingEmail,
    this.pendingPassword,
  });

  @override
  State<SellerActivationScreen> createState() => _SellerActivationScreenState();
}

class _SellerActivationScreenState extends State<SellerActivationScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  // Page 1 — Personal Info
  final _phoneController   = TextEditingController();
  final _cityController    = TextEditingController();
  final _addressController = TextEditingController();
  final _bioController     = TextEditingController();
  String? _selectedWilaya;

  // Page 2 — Business Info
  final _storeNameController = TextEditingController();
  final _storeDescController = TextEditingController();
  final _storeCityController = TextEditingController();
  String? _selectedStoreWilaya;
  final _ccpController = TextEditingController();
  XFile? _logoImage;

  // Page 3 — ID Verification
  XFile? _idDocumentImage;

  // Page 4 — Bank Details (CCP is here in the reference but we keep it on page 2)

  bool _loading = false;

  // Steps metadata
  static const _steps = [
    _StepMeta(icon: Icons.person_outline_rounded,   label: 'Profile Setup'),
    _StepMeta(icon: Icons.store_outlined,            label: 'Business Info'),
    _StepMeta(icon: Icons.verified_user_outlined,    label: 'ID Verification'),
    _StepMeta(icon: Icons.account_balance_outlined,  label: 'Bank Details'),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _bioController.dispose();
    _storeNameController.dispose();
    _storeDescController.dispose();
    _storeCityController.dispose();
    _ccpController.dispose();
    super.dispose();
  }

  // ── Navigation ──────────────────────────────────────────────────────────────
  void _nextPage() {
    if (_currentPage == 0) {
      if (_phoneController.text.trim().isEmpty ||
          _selectedWilaya == null ||
          _addressController.text.trim().isEmpty) {
        _showSnack('Please fill in all required fields.');
        return;
      }
    }
    if (_currentPage == 1) {
      if (_storeNameController.text.trim().isEmpty ||
          _selectedStoreWilaya == null) {
        _showSnack('Please fill in all required store fields.');
        return;
      }
      if (_ccpController.text.trim().isNotEmpty &&
          _ccpController.text.trim().replaceAll(' ', '').length != 16) {
        _showSnack('CCP number must be exactly 16 digits.');
        return;
      }
    }
    if (_currentPage < _steps.length - 1) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _prevPage() {
    _pageController.previousPage(
        duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  // ── Submit ──────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      // ── Step 1: register account if coming from sign-up flow ───────────────
      final isPendingSeller = widget.pendingUsername != null &&
          widget.pendingEmail != null &&
          widget.pendingPassword != null;

      if (isPendingSeller) {
        final auth = context.read<AuthProvider>();
        final registered = await auth.register(
          username: widget.pendingUsername!,
          email:    widget.pendingEmail!,
          password: widget.pendingPassword!,
        );
        if (!mounted) return;
        if (!registered) {
          _showSnack(auth.error ?? 'Registration failed.', color: Colors.red);
          setState(() => _loading = false);
          return;
        }
      }

      // ── Step 2: activate seller profile ────────────────────────────────────
      final token   = await AuthService.getAccessToken();
      final request = http.MultipartRequest(
          'POST', Uri.parse('${AuthService.baseUrl}/api/users/activate-seller/'));
      request.headers['Authorization'] = 'Bearer $token';

      request.fields['phone']             = _phoneController.text.trim();
      request.fields['wilaya']            = _selectedWilaya ?? '';
      request.fields['address']           = _addressController.text.trim();
      request.fields['bio']               = _bioController.text.trim();
      request.fields['store_name']        = _storeNameController.text.trim();
      request.fields['store_description'] = _storeDescController.text.trim();
      request.fields['store_city']        = _storeCityController.text.trim();
      request.fields['store_wilaya']      = _selectedStoreWilaya ?? '';
      request.fields['ccp']               =
          _ccpController.text.trim().replaceAll(' ', '');

      Future<void> attachImage(XFile? img, String fieldName) async {
        if (img == null) return;
        if (kIsWeb) {
          final bytes = await img.readAsBytes();
          request.files.add(
              http.MultipartFile.fromBytes(fieldName, bytes, filename: img.name));
        } else {
          request.files
              .add(await http.MultipartFile.fromPath(fieldName, img.path));
        }
      }

      await attachImage(_logoImage, 'logo');
      await attachImage(_idDocumentImage, 'id_document');

      final res     = await request.send();
      final resBody = await res.stream.bytesToString();

      if (!mounted) return;

      if (res.statusCode == 201) {
        await context.read<AuthProvider>().restoreSession();
        final msg = isPendingSeller
            ? '🎉 Welcome! Your seller account is ready.'
            : '🎉 Seller account activated!';
        _showSnack(msg, color: _kSuccess);
        Navigator.of(context).pushReplacementNamed('/main');
      } else {
        final body  = jsonDecode(resBody) as Map<String, dynamic>;
        _showSnack(body['detail'] ?? body.toString(), color: Colors.red);
      }
    } catch (e) {
      _showSnack('Error: $e', color: Colors.red);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: color));
  }

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final progress = (_currentPage + 1) / _steps.length;

    return Scaffold(
      backgroundColor: _kBg,
      body: Row(
        children: [
          // ── Sidebar ────────────────────────────────────────────────────────
          _Sidebar(currentPage: _currentPage, steps: _steps),

          // ── Main content ───────────────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                // Top bar
                _TopBar(onExit: () => Navigator.of(context).pop()),

                // Progress strip
                _ProgressStrip(
                    currentPage: _currentPage,
                    total: _steps.length,
                    progress: progress),

                // Page content
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics:    const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    children: [
                      // Page 1 — Personal Info
                      _PersonalInfoPage(
                        phoneController:   _phoneController,
                        cityController:    _cityController,
                        selectedWilaya:    _selectedWilaya,
                        onWilayaChanged:   (v) =>
                            setState(() => _selectedWilaya = v),
                        addressController: _addressController,
                        bioController:     _bioController,
                      ),
                      // Page 2 — Business Info
                      _BusinessInfoPage(
                        nameController:        _storeNameController,
                        descController:        _storeDescController,
                        cityController:        _storeCityController,
                        selectedWilaya:        _selectedStoreWilaya,
                        onWilayaChanged:       (v) =>
                            setState(() => _selectedStoreWilaya = v),
                        ccpController:         _ccpController,
                        logoImage:             _logoImage,
                        onPickLogo:            () async {
                          final img = await ImagePicker()
                              .pickImage(source: ImageSource.gallery);
                          if (img != null) setState(() => _logoImage = img);
                        },
                      ),
                      // Page 3 — ID Verification
                      _IDVerificationPage(
                        idDocumentImage: _idDocumentImage,
                        onPickIdDocument: () async {
                          final img = await ImagePicker()
                              .pickImage(source: ImageSource.gallery);
                          if (img != null)
                            setState(() => _idDocumentImage = img);
                        },
                      ),
                      // Page 4 — Bank Details (placeholder — CCP already collected)
                      const _BankDetailsPage(),
                    ],
                  ),
                ),

                // Bottom action bar
                _BottomBar(
                  currentPage: _currentPage,
                  totalPages:  _steps.length,
                  loading:     _loading,
                  onBack:      _prevPage,
                  onNext:      _currentPage == _steps.length - 1
                      ? _submit
                      : _nextPage,
                ),

              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Sidebar
// ═══════════════════════════════════════════════════════════════════════════════
class _StepMeta {
  final IconData icon;
  final String   label;
  const _StepMeta({required this.icon, required this.label});
}

class _Sidebar extends StatelessWidget {
  final int             currentPage;
  final List<_StepMeta> steps;

  const _Sidebar({required this.currentPage, required this.steps});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Brand
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _kPrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.storefront_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'NexusMarket',
                      style: TextStyle(
                        fontSize:   15,
                        fontWeight: FontWeight.w700,
                        color:      _kPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Seller Portal',
                  style: TextStyle(
                    fontSize:   13,
                    fontWeight: FontWeight.w700,
                    color:      _kText,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Onboarding Progress',
                  style: TextStyle(fontSize: 11, color: _kSubtext),
                ),
              ],
            ),
          ),
          Divider(color: _kBorder, height: 1),
          const SizedBox(height: 8),
          // Step items
          ...List.generate(steps.length, (i) {
            final isDone   = i < currentPage;
            final isActive = i == currentPage;
            return _SidebarItem(
              icon:     steps[i].icon,
              label:    steps[i].label,
              isActive: isActive,
              isDone:   isDone,
            );
          }),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String   label;
  final bool     isActive;
  final bool     isDone;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.isDone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color:        isActive ? _kPrimaryBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: isActive
            ? Border.all(color: _kPrimary.withOpacity(0.2))
            : null,
      ),
      child: ListTile(
        dense:        true,
        leading: Container(
          width:  28,
          height: 28,
          decoration: BoxDecoration(
            color: isDone
                ? _kSuccess.withOpacity(0.12)
                : isActive
                    ? _kPrimary.withOpacity(0.12)
                    : Colors.grey.shade100,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isDone ? Icons.check_circle_rounded : icon,
            size:  15,
            color: isDone
                ? _kSuccess
                : isActive
                    ? _kPrimary
                    : Colors.grey.shade400,
          ),
        ),
        title: Text(
          label,
          style: TextStyle(
            fontSize:   13,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            color:      isActive ? _kPrimary : _kSubtext,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Top Bar
// ═══════════════════════════════════════════════════════════════════════════════
class _TopBar extends StatelessWidget {
  final VoidCallback onExit;
  const _TopBar({required this.onExit});

  @override
  Widget build(BuildContext context) {
    return Container(
      height:  56,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border(bottom: BorderSide(color: _kBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton.icon(
            onPressed: onExit,
            icon:  const Icon(Icons.logout_rounded, size: 16, color: _kSubtext),
            label: const Text('Save & Exit',
                style: TextStyle(color: _kSubtext, fontSize: 13)),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
          ),
          const SizedBox(width: 12),
          Container(
            width:  32,
            height: 32,
            decoration: BoxDecoration(
              color:  Colors.grey.shade100,
              shape:  BoxShape.circle,
            ),
            child: const Icon(Icons.help_outline_rounded,
                size: 16, color: _kSubtext),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Progress Strip
// ═══════════════════════════════════════════════════════════════════════════════
class _ProgressStrip extends StatelessWidget {
  final int    currentPage;
  final int    total;
  final double progress;

  const _ProgressStrip({
    required this.currentPage,
    required this.total,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final pct = ((progress) * 100).round();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STEP ${currentPage + 1} OF $total',
                style: const TextStyle(
                  fontSize:   11,
                  fontWeight: FontWeight.w700,
                  color:      _kSubtext,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$pct% COMPLETE',
                style: const TextStyle(
                  fontSize:   11,
                  fontWeight: FontWeight.w700,
                  color:      _kPrimary,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value:           progress,
              minHeight:       5,
              backgroundColor: Colors.grey.shade200,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(_kPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Bottom Action Bar
// ═══════════════════════════════════════════════════════════════════════════════
class _BottomBar extends StatelessWidget {
  final int        currentPage;
  final int        totalPages;
  final bool       loading;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const _BottomBar({
    required this.currentPage,
    required this.totalPages,
    required this.loading,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final isLast = currentPage == totalPages - 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: Row(
        children: [
          const Spacer(),
          if (currentPage > 0) ...[
            OutlinedButton(
              onPressed: loading ? null : onBack,
              style: OutlinedButton.styleFrom(
                side:    const BorderSide(color: _kBorder),
                shape:   RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                foregroundColor: _kText,
              ),
              child: const Text('Back'),
            ),
            const SizedBox(width: 12),
          ],
          ElevatedButton(
            onPressed: loading ? null : onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              elevation:       0,
              padding: const EdgeInsets.symmetric(
                  horizontal: 28, vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: loading
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(isLast ? 'Activate Account' : 'Next Step'),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Shared Widgets
// ═══════════════════════════════════════════════════════════════════════════════

// Styled card container
class _FormCard extends StatelessWidget {
  final String  title;
  final IconData titleIcon;
  final List<Widget> children;

  const _FormCard(
      {required this.title, required this.titleIcon, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Icon(titleIcon, size: 17, color: _kPrimary),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        fontSize:   14,
                        fontWeight: FontWeight.w700,
                        color:      _kText)),
              ],
            ),
          ),
          Divider(color: _kBorder, height: 1),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children),
          ),
        ],
      ),
    );
  }
}

// Field label
class _Label extends StatelessWidget {
  final String text;
  final bool   required;
  const _Label(this.text, {this.required = false});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600, color: _kText),
        children: [
          TextSpan(text: text.toUpperCase()),
          if (required)
            const TextSpan(
                text:  ' *',
                style: TextStyle(color: Colors.red)),
        ],
      ),
    );
  }
}

// Styled text field
class _STextField extends StatelessWidget {
  final TextEditingController controller;
  final String                hintText;
  final TextInputType         keyboardType;
  final TextInputAction       textInputAction;
  final int                   maxLines;
  final int?                  maxLength;
  final Widget?               prefixIcon;
  final List<TextInputFormatter>? inputFormatters;
  final String?               counterText;

  const _STextField({
    required this.controller,
    required this.hintText,
    this.keyboardType       = TextInputType.text,
    this.textInputAction    = TextInputAction.next,
    this.maxLines           = 1,
    this.maxLength,
    this.prefixIcon,
    this.inputFormatters,
    this.counterText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller:      controller,
      keyboardType:    maxLines > 1 ? TextInputType.multiline : keyboardType,
      textInputAction: maxLines > 1 ? TextInputAction.newline : textInputAction,
      maxLines:        maxLines,
      maxLength:       maxLength,
      inputFormatters: inputFormatters,
      style:           const TextStyle(fontSize: 14, color: _kText),
      decoration: InputDecoration(
        hintText:           hintText,
        hintStyle:          const TextStyle(color: Color(0xFFD1D5DB), fontSize: 14),
        prefixIcon:         prefixIcon,
        alignLabelWithHint: maxLines > 1,
        counterText:        counterText,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 13),
        filled:      true,
        fillColor:   Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kPrimary, width: 1.5),
        ),
      ),
    );
  }
}

// Wilaya dropdown
class _WilayaDropdown extends StatelessWidget {
  final String?                  value;
  final ValueChanged<String?>    onChanged;

  const _WilayaDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value:       value,
      onChanged:   onChanged,
      isExpanded:  true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded,
          color: _kSubtext, size: 20),
      decoration: InputDecoration(
        hintText:  'Select Wilaya',
        hintStyle: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 14),
        prefixIcon: const Icon(Icons.map_outlined, size: 18, color: _kSubtext),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 13),
        filled:      true,
        fillColor:   Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kPrimary, width: 1.5),
        ),
      ),
      items: kWilayas.map((w) => DropdownMenuItem(
        value: w,
        child: Text(w, style: const TextStyle(fontSize: 14, color: _kText)),
      )).toList(),
    );
  }
}

// Image picker box
class _ImagePickerBox extends StatelessWidget {
  final XFile?       image;
  final String       label;
  final String       subLabel;
  final VoidCallback onTap;
  final double       aspectRatio;

  const _ImagePickerBox({
    required this.image,
    required this.label,
    required this.onTap,
    this.subLabel   = '',
    this.aspectRatio = 16 / 7,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Container(
          decoration: BoxDecoration(
            color:        image != null
                ? _kPrimaryBg
                : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(10),
            border:       Border.all(
              color:     image != null ? _kPrimary : _kBorder,
              width:     1.5,
              style:     BorderStyle.solid,
            ),
          ),
          child: image != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: kIsWeb
                      ? Image.network(image!.path, fit: BoxFit.contain)
                      : Image.file(File(image!.path), fit: BoxFit.contain),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding:     const EdgeInsets.all(12),
                      decoration:  BoxDecoration(
                        color:        _kPrimary.withOpacity(0.08),
                        shape:        BoxShape.circle,
                      ),
                      child: const Icon(Icons.cloud_upload_outlined,
                          color: _kPrimary, size: 26),
                    ),
                    const SizedBox(height: 10),
                    Text(label,
                        style: const TextStyle(
                            fontSize:   13,
                            fontWeight: FontWeight.w600,
                            color:      _kText)),
                    if (subLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(subLabel,
                          style: const TextStyle(
                              fontSize: 11, color: _kSubtext)),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Page 1 — Personal Information
// ═══════════════════════════════════════════════════════════════════════════════
class _PersonalInfoPage extends StatelessWidget {
  final TextEditingController phoneController;
  final TextEditingController cityController;
  final String?               selectedWilaya;
  final ValueChanged<String?> onWilayaChanged;
  final TextEditingController addressController;
  final TextEditingController bioController;

  const _PersonalInfoPage({
    required this.phoneController,
    required this.cityController,
    required this.selectedWilaya,
    required this.onWilayaChanged,
    required this.addressController,
    required this.bioController,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Personal Information',
              style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w800, color: _kText,
                  letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text(
            'Help us build trust in the community by completing your profile details. '
            'This information is used for verification purposes.',
            style: TextStyle(fontSize: 13, color: _kSubtext, height: 1.5),
          ),
          const SizedBox(height: 24),

          _FormCard(
            title:     '',
            titleIcon: Icons.person_outline_rounded,
            children: [
              // Phone
              const _Label('Phone Number', required: true),
              const SizedBox(height: 6),
              _STextField(
                controller:   phoneController,
                hintText:     '+213 000 000 000',
                keyboardType: TextInputType.phone,
                prefixIcon:   const Icon(Icons.phone_outlined,
                    size: 18, color: _kSubtext),
              ),
              const SizedBox(height: 16),

              // City + Wilaya row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Label('City', required: true),
                        const SizedBox(height: 6),
                        _STextField(
                          controller: cityController,
                          hintText:   'e.g. Algiers',
                          prefixIcon: const Icon(Icons.location_city_outlined,
                              size: 18, color: _kSubtext),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Label('Wilaya', required: true),
                        const SizedBox(height: 6),
                        _WilayaDropdown(
                            value:     selectedWilaya,
                            onChanged: onWilayaChanged),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Address
              const _Label('Detailed Address', required: true),
              const SizedBox(height: 6),
              _STextField(
                controller: addressController,
                hintText:   'Street name, building number, apartment...',
                maxLines:   3,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 42),
                  child: Icon(Icons.home_outlined,
                      size: 18, color: _kSubtext),
                ),
              ),
              const SizedBox(height: 16),

              // Bio
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  _Label('Tell Us About Yourself (Bio)'),
                  Text('0 / 500',
                      style: TextStyle(fontSize: 11, color: _kSubtext)),
                ],
              ),
              const SizedBox(height: 6),
              _STextField(
                controller: bioController,
                hintText:   'A brief description of who you are and what you sell...',
                maxLines:   4,
                maxLength:  500,
                counterText: '',
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 58),
                  child: Icon(Icons.edit_note_rounded,
                      size: 18, color: _kSubtext),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Page 2 — Business Information
// ═══════════════════════════════════════════════════════════════════════════════
class _BusinessInfoPage extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController descController;
  final TextEditingController cityController;
  final String?               selectedWilaya;
  final ValueChanged<String?> onWilayaChanged;
  final TextEditingController ccpController;
  final XFile?                logoImage;
  final VoidCallback          onPickLogo;

  const _BusinessInfoPage({
    required this.nameController,
    required this.descController,
    required this.cityController,
    required this.selectedWilaya,
    required this.onWilayaChanged,
    required this.ccpController,
    required this.logoImage,
    required this.onPickLogo,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Business Information',
              style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w800, color: _kText,
                  letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text(
            'Configure your public shop presence and how you\'ll receive your payouts.',
            style: TextStyle(fontSize: 13, color: _kSubtext, height: 1.5),
          ),
          const SizedBox(height: 24),

          // Store Details card
          _FormCard(
            title:     'Store Details',
            titleIcon: Icons.store_outlined,
            children: [
              const _Label('Store Name', required: true),
              const SizedBox(height: 6),
              _STextField(
                controller: nameController,
                hintText:   'e.g. Urban Threads Collective',
              ),
              const SizedBox(height: 16),
              const _Label('Store Description'),
              const SizedBox(height: 6),
              _STextField(
                controller: descController,
                hintText:   'Tell customers what makes your shop unique...',
                maxLines:   3,
              ),
              const SizedBox(height: 16),
              const _Label('Store Logo'),
              const SizedBox(height: 6),
              _ImagePickerBox(
                image:    logoImage,
                label:    'Click or drag image to upload',
                subLabel: 'PNG, JPG up to 5MB',
                onTap:    onPickLogo,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Location card
          _FormCard(
            title:     'Location',
            titleIcon: Icons.location_on_outlined,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Label('Wilaya', required: true),
                        const SizedBox(height: 6),
                        _WilayaDropdown(
                            value:     selectedWilaya,
                            onChanged: onWilayaChanged),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Label('City', required: true),
                        const SizedBox(height: 6),
                        _STextField(
                          controller: cityController,
                          hintText:   'Select City',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Payout / CCP card
          _FormCard(
            title:     'Payout Information',
            titleIcon: Icons.account_balance_outlined,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  _Label('CCP Account Number', required: true),
                  Tooltip(
                    message: 'Your 16-digit Algérie Poste CCP number',
                    child: Icon(Icons.info_outline_rounded,
                        size: 15, color: _kSubtext),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _STextField(
                controller:   ccpController,
                hintText:     '0000000000000000',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(16),
                  _CcpFormatter(),
                ],
                prefixIcon: const Icon(Icons.credit_card_outlined,
                    size: 18, color: _kSubtext),
              ),
              const SizedBox(height: 6),
              const Text(
                'ⓘ  Your CCP is only used to send payouts and is never shared with buyers.',
                style: TextStyle(fontSize: 11, color: _kSubtext),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Formats 16 digits as groups of 4: 1234 5678 9012 3456
class _CcpFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(' ', '');
    if (digits.length > 16) return oldValue;
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final str    = buffer.toString();
    final offset = str.length;
    return TextEditingValue(
      text:      str,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Page 3 — ID Verification
// ═══════════════════════════════════════════════════════════════════════════════
class _IDVerificationPage extends StatelessWidget {
  final XFile?       idDocumentImage;
  final VoidCallback onPickIdDocument;

  const _IDVerificationPage({
    required this.idDocumentImage,
    required this.onPickIdDocument,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Identity Verification',
              style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w800, color: _kText,
                  letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text(
            'To ensure a safe community for all members, we require a valid '
            'government-issued ID from our sellers.',
            style: TextStyle(fontSize: 13, color: _kSubtext, height: 1.5),
          ),
          const SizedBox(height: 24),

          _FormCard(
            title:     'Accepted Documents',
            titleIcon: Icons.verified_user_outlined,
            children: [
              Row(
                children: [
                  _DocTypeChip(label: 'Passport',
                      icon: Icons.book_outlined, selected: true),
                  const SizedBox(width: 10),
                  _DocTypeChip(label: 'National ID',
                      icon: Icons.badge_outlined, selected: false),
                ],
              ),
              const SizedBox(height: 14),
              _BulletNote(
                  text: 'The document must be valid and not expired.'),
              _BulletNote(
                  text: 'Four corners of the document must be visible.'),
              _BulletNote(
                  text: 'The image should be high resolution and clear.'),
              const SizedBox(height: 16),
              _ImagePickerBox(
                image:       idDocumentImage,
                label:       'Upload document',
                subLabel:    'Drag and drop your file here or browse files',
                onTap:       onPickIdDocument,
                aspectRatio: 16 / 8,
              ),
              const SizedBox(height: 8),
              Center(
                child: Wrap(
                  spacing: 12,
                  children: [
                    _FileTypeChip(label: 'JPG'),
                    _FileTypeChip(label: 'PNG'),
                    _FileTypeChip(label: 'PDF'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DocTypeChip extends StatelessWidget {
  final String   label;
  final IconData icon;
  final bool     selected;

  const _DocTypeChip(
      {required this.label, required this.icon, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:     const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration:  BoxDecoration(
        color:        selected ? _kPrimaryBg : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border:       Border.all(
            color:  selected ? _kPrimary : _kBorder, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16,
              color: selected ? _kPrimary : _kSubtext),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize:   13,
                  fontWeight: FontWeight.w600,
                  color:      selected ? _kPrimary : _kSubtext)),
        ],
      ),
    );
  }
}

class _BulletNote extends StatelessWidget {
  final String text;
  const _BulletNote({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ',
              style: TextStyle(color: _kPrimary, fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 12, color: _kSubtext, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _FileTypeChip extends StatelessWidget {
  final String label;
  const _FileTypeChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        Colors.grey.shade100,
        borderRadius: BorderRadius.circular(4),
        border:       Border.all(color: _kBorder),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: _kSubtext)),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Page 4 — Bank Details (placeholder)
// ═══════════════════════════════════════════════════════════════════════════════
class _BankDetailsPage extends StatelessWidget {
  const _BankDetailsPage();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bank Details',
              style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w800, color: _kText,
                  letterSpacing: -0.5)),
          const SizedBox(height: 6),
          const Text(
            'Review and confirm your payout information before activating your seller account.',
            style: TextStyle(fontSize: 13, color: _kSubtext, height: 1.5),
          ),
          const SizedBox(height: 24),
          _FormCard(
            title:     'Confirmation',
            titleIcon: Icons.check_circle_outline_rounded,
            children: [
              Container(
                padding:     const EdgeInsets.all(20),
                decoration:  BoxDecoration(
                  color:        _kSuccess.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                  border:       Border.all(color: _kSuccess.withOpacity(0.2)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.check_circle_rounded,
                        color: _kSuccess, size: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your CCP account has been recorded. '
                        'Click "Activate Account" to complete your seller setup.',
                        style: TextStyle(
                            fontSize: 13, color: _kText, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}