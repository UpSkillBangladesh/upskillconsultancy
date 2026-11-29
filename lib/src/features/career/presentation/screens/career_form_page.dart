import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';
import 'package:upskill_consultancy/src/services/dio_service.dart';

/// Native Career Placement & Job Application Screen
/// Navigated from the Home Screen "Fast-Track Your Tech Career" hero banner.
/// Directly synchronizes applicant profile and resume with UpSkill Wix CRM & CMS.
class CareerFormPage extends StatefulWidget {
  final String? initialRole;
  const CareerFormPage({super.key, this.initialRole});

  @override
  State<CareerFormPage> createState() => _CareerFormPageState();
}

class _CareerFormPageState extends State<CareerFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _resumeLinkController;
  late final TextEditingController _goalsController;

  late final List<String> _openRoles;

  static const List<String> _defaultRoles = [
    'Business Analyst Trainer (Remote)',
    'Data Analyst Trainer (Remote)',
    'QA Automation Trainer (Remote)',
    'Software Development Trainer (Remote)',
    'AI Engineering Trainer (Remote)',
    'Cyber Security Engineer (Hybrid)',
    'Project Manager (Hybrid)',
    'HR & Technical Recruiter (Hybrid)',
    'Graphic Designer (Hybrid)',
    'Office Admin (Hybrid)',
    'IT Career Placement & 1-on-1 Mentorship',
  ];

  static const List<String> _experienceLevels = [
    'Fresher / Entry Level (0 - 1 yr)',
    'Junior (1 - 3 yrs)',
    'Mid-Level (3 - 5 yrs)',
    'Senior / Lead (5+ yrs)',
  ];

  late String _selectedRole;
  String _selectedExperience = _experienceLevels[1];
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _openRoles = List<String>.from(_defaultRoles);
    if (widget.initialRole != null && widget.initialRole!.trim().isNotEmpty) {
      final role = widget.initialRole!.trim();
      final match = _openRoles.firstWhere(
        (r) => r.toLowerCase().contains(role.toLowerCase()) || role.toLowerCase().contains(r.toLowerCase()),
        orElse: () => '',
      );
      if (match.isNotEmpty) {
        _selectedRole = match;
      } else {
        _openRoles.insert(0, role);
        _selectedRole = role;
      }
    } else {
      _selectedRole = _openRoles.first;
    }
    final user = context.read<SessionBloc>().state.user;
    final initialName = (user?.name ?? user?.displayName ?? '').trim();
    final initialEmail = (user?.email ?? '').trim();
    final initialPhone = (user?.phone ?? '').trim();

    _nameController = TextEditingController(text: initialName);
    _emailController = TextEditingController(text: initialEmail);
    _phoneController = TextEditingController(text: initialPhone);
    _resumeLinkController = TextEditingController();
    _goalsController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _resumeLinkController.dispose();
    _goalsController.dispose();
    super.dispose();
  }

  Future<void> _submitCareerApplication() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final resumeLink = _resumeLinkController.text.trim();
    final goals = _goalsController.text.trim();
    final refNum = 'UC-CAREER-${10000 + DateTime.now().millisecondsSinceEpoch % 90000}';

    final fullDescription = 'Target Role: $_selectedRole\n'
        'Experience: $_selectedExperience\n'
        '${resumeLink.isNotEmpty ? "Portfolio / Resume Link: $resumeLink\n" : ""}'
        'Career Goals & Notes: $goals';

    try {
      // 1. Try Velo HTTP endpoint if available
      final veloRes = await DioService.instance.post('/requestConsultation', data: {
        'name': name,
        'email': email,
        'phone': phone,
        'serviceTitle': 'Career Application: $_selectedRole',
        'serviceId': 'career_${_selectedRole.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
        'requestType': 'CAREER_APPLICATION',
        'description': fullDescription,
        'preferredSlot': _selectedExperience,
        'preferredDate': DateTime.now().toIso8601String().split('T').first,
      });

      bool sent = false;
      String? serverError;
      veloRes.fold(
        (failure) => serverError = failure.message,
        (r) {
          final data = r.data;
          if (data is Map && data['success'] == true) {
            sent = true;
          } else if (data is Map && data['message'] != null) {
            serverError = data['message'].toString();
          }
        },
      );

      if (!sent) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
            _errorMessage = serverError ?? 'Unable to submit application. Please try again.';
          });
        }
        return;
      }

      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSuccessDialog(
          context: context,
          refNum: refNum,
          name: name,
          email: email,
          role: _selectedRole,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'Submission error: ${e.toString()}';
        });
      }
    }
  }

  void _showSuccessDialog({
    required BuildContext context,
    required String refNum,
    required String name,
    required String email,
    required String role,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF0D9488).withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: const Icon(
                IconsaxPlusBold.verify,
                color: Color(0xFF0D9488),
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Application Received!',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Reference: $refNum',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0D9488),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const Divider(height: 14),
                  Row(
                    children: [
                      const Icon(IconsaxPlusLinear.user, size: 14, color: Color(0xFF0D9488)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(IconsaxPlusLinear.sms, size: 14, color: Color(0xFF0D9488)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 11.5, color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Your profile and application have been delivered directly to the UpSkill HR & Recruitment team. Our hiring committee will review your submission and contact you shortly.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                height: 1.45,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(dlgCtx);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: Text(
                  'Done',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Career Application',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            IconsaxPlusBold.briefcase,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fast-Track Your Tech Career',
                                style: GoogleFonts.poppins(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Official UpSkill Recruitment & Placements',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Apply for open corporate positions, trainer roles, or connect with our industry recruitment team for 1-on-1 career transition mentorship.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 1.45,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade900.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade700),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, size: 18, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.inter(fontSize: 12, color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Role Dropdown
              Text(
                'Target Role / Opportunity *',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                isExpanded: true,
                items: _openRoles.map((role) {
                  return DropdownMenuItem<String>(
                    value: role,
                    child: Text(
                      role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 13),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedRole = val);
                },
                decoration: InputDecoration(
                  prefixIcon: const Icon(IconsaxPlusLinear.ranking_1, size: 20, color: Color(0xFF0D9488)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Experience Dropdown
              Text(
                'Years of Technical Experience *',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedExperience,
                isExpanded: true,
                items: _experienceLevels.map((exp) {
                  return DropdownMenuItem<String>(
                    value: exp,
                    child: Text(
                      exp,
                      style: GoogleFonts.inter(fontSize: 13),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedExperience = val);
                },
                decoration: InputDecoration(
                  prefixIcon: const Icon(IconsaxPlusLinear.timer_1, size: 20, color: Color(0xFF0D9488)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Full Name
              Text(
                'Full Name *',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style: GoogleFonts.inter(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'e.g. Jason Myers',
                  prefixIcon: const Icon(IconsaxPlusLinear.user, size: 20, color: Color(0xFF0D9488)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().length < 2) {
                    return 'Please enter your full name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Email
              Text(
                'Email Address *',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: GoogleFonts.inter(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'e.g. candidate@example.com',
                  prefixIcon: const Icon(IconsaxPlusLinear.sms, size: 20, color: Color(0xFF0D9488)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your email';
                  }
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val.trim())) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Phone
              Text(
                'Phone Number *',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: GoogleFonts.inter(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'e.g. +1 (973) 555-0182',
                  prefixIcon: const Icon(IconsaxPlusLinear.call, size: 20, color: Color(0xFF0D9488)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().length < 6) {
                    return 'Please enter a contact phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Resume / Portfolio Link
              Text(
                'Resume / LinkedIn / GitHub Link',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _resumeLinkController,
                keyboardType: TextInputType.url,
                style: GoogleFonts.inter(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'e.g. https://linkedin.com/in/yourprofile or Google Drive link',
                  prefixIcon: const Icon(IconsaxPlusLinear.link, size: 20, color: Color(0xFF0D9488)),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Career Goals & Description
              Text(
                'Career Goals & Technical Background *',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _goalsController,
                minLines: 4,
                maxLines: 6,
                style: GoogleFonts.inter(fontSize: 13.5, height: 1.4),
                decoration: InputDecoration(
                  hintText: 'Describe your relevant technical experience, key tools/frameworks, certifications, and what you aim to achieve...',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 60),
                    child: Icon(IconsaxPlusLinear.document_text, size: 20, color: Color(0xFF0D9488)),
                  ),
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.6),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please tell us about your background and goals';
                  }
                  if (val.trim().length < 10) {
                    return 'Please provide at least 10 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitCareerApplication,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(IconsaxPlusBold.send_2, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Submit Career Application',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 12),

              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shield_outlined, size: 14, color: Color(0xFF0D9488)),
                    const SizedBox(width: 6),
                    Text(
                      'Directly delivered to UpSkill HR & Recruitment Team',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
