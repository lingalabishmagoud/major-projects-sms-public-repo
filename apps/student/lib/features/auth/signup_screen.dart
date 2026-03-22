import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';

class StudentSignupScreen extends ConsumerStatefulWidget {
  const StudentSignupScreen({super.key});

  @override
  ConsumerState<StudentSignupScreen> createState() => _StudentSignupScreenState();
}

class _StudentSignupScreenState extends ConsumerState<StudentSignupScreen> {
  // Form fields
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _rollNumberController = TextEditingController();
  final _otpController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  int? _selectedYear;
  String? _selectedBranch;

  // OTP step
  bool _otpSent = false;
  String? _otpUserId; // returned by sendOtp — used to verify

  final List<int> _years = [1, 2, 3, 4];
  final List<Map<String, String>> _branches = [
    {'code': 'CSE', 'label': 'CSE (Computer Science & Engineering)'},
    {'code': 'DS', 'label': 'DS (Data Science)'},
    {'code': 'CS', 'label': 'CS (Cyber Security)'},
    {'code': 'AIML', 'label': 'AIML (AI & Machine Learning)'},
  ];

  static const _disposableDomains = [
    'faxzu.com', 'temp-mail.org', '10minutemail.com', 'guerrillamail.com',
    'mailinator.com', 'yopmail.com', 'throwawaymail.com', 'tempmail.com',
    'temp-mail.com', 'emailondeck.com', 'trashmail.com', 'maildrop.cc',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _rollNumberController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  /// Step 1: Validate form and send OTP to email for verification
  Future<void> _sendVerificationOtp() async {
    final email = _emailController.text.trim();

    // Block disposable emails
    final domain = email.split('@').lastOrNull?.toLowerCase() ?? '';
    if (_disposableDomains.contains(domain)) {
      _showDialog('Email Not Allowed',
          'Disposable or temporary email addresses are not accepted.\nPlease use a real email address (Gmail, Outlook, etc.).');
      return;
    }

    // Validate all fields
    if (_nameController.text.trim().isEmpty ||
        email.isEmpty ||
        _passwordController.text.trim().isEmpty ||
        _rollNumberController.text.trim().isEmpty ||
        _selectedYear == null ||
        _selectedBranch == null) {
      _showDialog('Missing Information', 'Please fill in all fields before continuing.');
      return;
    }

    if (_passwordController.text.trim().length < 8) {
      _showDialog('Weak Password', 'Password must be at least 8 characters long.');
      return;
    }

    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);

    try {
      await authService.signOut(); // clear any stale session
      final token = await authService.sendOtp(email: email);
      setState(() {
        _otpSent = true;
        _otpUserId = token.userId;
      });
    } on AppwriteException catch (e) {
      _showDialog('Failed to Send OTP', e.message ?? 'Could not send verification code. Please try again.');
    } catch (e) {
      _showDialog('Error', 'An unexpected error occurred. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Step 2: Verify OTP then create the account + profile
  Future<void> _verifyAndCreateAccount() async {
    final otp = _otpController.text.trim();
    if (otp.isEmpty || _otpUserId == null) {
      _showDialog('OTP Required', 'Please enter the 6-digit code sent to your email.');
      return;
    }

    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);

    try {
      // Verify OTP — this creates a valid session for the verified email
      await authService.loginWithOtp(userId: _otpUserId!, secret: otp);

      // Now set the user's actual name and password on the already-created account
      await authService.updateName(_nameController.text.trim());
      await authService.updatePassword(_passwordController.text.trim());

      // Create the profile document in the Database
      final currentUser = await authService.getCurrentUser();
      if (currentUser == null) throw Exception('Session lost after OTP verification.');

      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final databases = Databases(client);

      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: currentUser.$id,
        data: {
          'user_id': currentUser.$id,
          'email': _emailController.text.trim(),
          'full_name': _nameController.text.trim(),
          'role': 'student',
          'is_active': false,           // Requires admin approval
          'is_email_verified': true,    // Confirmed via OTP ✅
          'roll_number': _rollNumberController.text.trim(),
          'year': _selectedYear,
          'branch': _selectedBranch,
        },
      );

      // Sign them out — they must wait for admin to approve
      await authService.signOut();

      if (mounted) {
        _showDialog(
          'Account Created! 🎉',
          'Your email has been verified ✅\n\nYour account is now pending admin approval. You will receive access once the admin reviews and approves your details.',
          isSuccess: true,
        );
      }
    } on AppwriteException catch (e) {
      final msg = e.message ?? 'Unknown error';
      if (msg.toLowerCase().contains('document_already_exists') ||
          msg.toLowerCase().contains('already exists')) {
        _showDialog('Account Exists',
            'An account with this email already exists. Please log in instead.');
      } else if (msg.toLowerCase().contains('invalid') || msg.toLowerCase().contains('token')) {
        _showDialog('Invalid OTP',
            'The verification code you entered is incorrect or has expired.\nPlease request a new code.');
        setState(() {
          _otpSent = false;
          _otpController.clear();
        });
      } else {
        _showDialog('Signup Failed', msg);
      }
    } catch (e) {
      _showDialog('Error', e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: GlassContainer(
                opacity: 0.1,
                padding: const EdgeInsets.all(20),
                borderRadius: BorderRadius.circular(30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Back button + header
                    Row(
                      children: [
                        if (_otpSent)
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios, color: Colors.white70, size: 20),
                            onPressed: () => setState(() {
                              _otpSent = false;
                              _otpController.clear();
                            }),
                          ),
                        Expanded(
                          child: Column(
                            children: [
                              Icon(
                                _otpSent ? Icons.mark_email_read_outlined : Icons.person_add_alt_1,
                                size: 48,
                                color: AppTheme.neonCyan,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _otpSent ? 'Verify Your Email' : 'Join Us',
                                style: AppTheme.displayLarge.copyWith(fontSize: 26),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _otpSent
                                    ? 'Enter the 6-digit code sent to\n${_emailController.text.trim()}'
                                    : 'Create your student portal account.',
                                style: AppTheme.bodyMedium.copyWith(color: Colors.white60),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // ── STEP 1: Form ──────────────────────────────────────────
                    if (!_otpSent) ...[
                      _field(_nameController, 'Full Name', Icons.person_outline),
                      const SizedBox(height: 14),
                      _field(_rollNumberController, 'Roll Number', Icons.tag, inputType: TextInputType.number),
                      const SizedBox(height: 14),
                      _field(_emailController, 'Email Address', Icons.email_outlined, inputType: TextInputType.emailAddress),
                      const SizedBox(height: 14),
                      // Password field with eye toggle
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: const TextStyle(color: Colors.white),
                        decoration: _glassInputDecoration('Password (min 8 chars)', Icons.lock_outline).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.white54),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Year dropdown
                      DropdownButtonFormField<int>(
                        value: _selectedYear,
                        dropdownColor: const Color(0xFF1E1E2E),
                        style: const TextStyle(color: Colors.white),
                        decoration: _glassInputDecoration('Year', Icons.school_outlined),
                        items: _years.map((y) => DropdownMenuItem(
                          value: y,
                          child: Text('Year $y', style: const TextStyle(color: Colors.white)),
                        )).toList(),
                        onChanged: (v) => setState(() => _selectedYear = v),
                      ),
                      const SizedBox(height: 14),
                      // Branch dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedBranch,
                        dropdownColor: const Color(0xFF1E1E2E),
                        style: const TextStyle(color: Colors.white),
                        decoration: _glassInputDecoration('Branch', Icons.category_outlined),
                        isExpanded: true,
                        items: _branches.map((b) => DropdownMenuItem(
                          value: b['code'],
                          child: Text(b['label']!, style: const TextStyle(color: Colors.white, fontSize: 13)),
                        )).toList(),
                        onChanged: (v) => setState(() => _selectedBranch = v),
                      ),
                      const SizedBox(height: 28),
                      _primaryButton('SEND VERIFICATION CODE', Icons.send_outlined, _sendVerificationOtp),
                    ],

                    // ── STEP 2: OTP ───────────────────────────────────────────
                    if (_otpSent) ...[
                      TextFormField(
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          letterSpacing: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        decoration: _glassInputDecoration('• • • • • •', Icons.pin_outlined).copyWith(counterText: ''),
                      ),
                      const SizedBox(height: 24),
                      _primaryButton('VERIFY & CREATE ACCOUNT', Icons.verified_user_outlined, _verifyAndCreateAccount),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton.icon(
                          icon: const Icon(Icons.refresh, color: Colors.white54, size: 16),
                          label: const Text('Resend Code', style: TextStyle(color: Colors.white54)),
                          onPressed: _isLoading ? null : _sendVerificationOtp,
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    // Login link
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Already have an ID?', style: AppTheme.bodyMedium.copyWith(color: Colors.white54)),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Login', style: TextStyle(color: AppTheme.neonGreen, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)),
            ),
        ],
      ),
    );
  }

  Widget _primaryButton(String label, IconData icon, VoidCallback onTap) {
    return SpringButton(
      onTap: _isLoading ? () {} : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppTheme.neonCyan, Colors.blueAccent]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppTheme.neonCyan.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 4))],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint, IconData icon,
      {TextInputType inputType = TextInputType.text}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: inputType,
      style: const TextStyle(color: Colors.white),
      decoration: _glassInputDecoration(hint, icon),
    );
  }

  InputDecoration _glassInputDecoration(String hint, IconData icon) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      prefixIcon: Icon(icon, color: Colors.white54),
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.white10)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.neonCyan)),
    );
  }

  void _showDialog(String title, String message, {bool isSuccess = false}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle_outline : Icons.error_outline,
              color: isSuccess ? Colors.greenAccent : Colors.redAccent,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ],
        ),
        content: Text(message,
            style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (isSuccess) Navigator.pop(context); // go back to login on success
            },
            child: Text('OK',
                style: TextStyle(
                    color: isSuccess ? Colors.greenAccent : AppTheme.neonCyan,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
