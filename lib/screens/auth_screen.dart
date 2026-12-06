// lib/screens/auth_screen.dart
// MindEase – Redesigned Role Selection, Student Login/Registration,
// and Counsellor Login screens. Role is strictly verified from Supabase profiles.

import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common/mindease_illustrations.dart';

enum AuthPortal { student, counsellor }

class AuthScreen extends StatefulWidget {
  final void Function(void _) onAuthenticated;
  final AuthPortal? initialPortal;

  const AuthScreen({
    super.key,
    required this.onAuthenticated,
    this.initialPortal,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  AuthPortal? _portal;
  bool _isRegister = false;
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  bool _share = false;
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;
  String? _success;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _portal = widget.initialPortal;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _deptCtrl.dispose();
    super.dispose();
  }

  void _selectPortal(AuthPortal portal) {
    setState(() {
      _portal = portal;
      _isRegister = false;
      _error = null;
      _success = null;
    });
  }

  void _backToRoleSelection() {
    if (_loading) return;
    setState(() {
      _portal = null;
      _isRegister = false;
      _error = null;
      _success = null;
    });
  }

  Future<void> _submit() async {
    final portal = _portal;
    if (portal == null) return;

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _error = 'Please enter your email and password.';
        _success = null;
      });
      return;
    }
    if (!_emailRegex.hasMatch(email)) {
      setState(() {
        _error = 'Please enter a valid email address.';
        _success = null;
      });
      return;
    }
    if (_isRegister && portal == AuthPortal.student) {
      if (_nameCtrl.text.trim().isEmpty) {
        setState(() {
          _error = 'Please enter your full name.';
          _success = null;
        });
        return;
      }
      if (password.length < 6) {
        setState(() {
          _error = 'Password must be at least 6 characters.';
          _success = null;
        });
        return;
      }
    }

    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });

    String? err;
    if (_isRegister && portal == AuthPortal.student) {
      err = await AppState().signUpStudent(
        email: email,
        password: password,
        fullName: _nameCtrl.text.trim(),
        department: _deptCtrl.text.trim(),
        shareDataWithCounsellor: _share,
      );
    } else {
      err = await AppState().signInWithPassword(
        email,
        password,
        expectedRole: portal == AuthPortal.counsellor
            ? UserRole.counsellor
            : UserRole.student,
      );
    }

    if (!mounted) return;
    setState(() => _loading = false);

    if (err != null) {
      setState(() => _error = err);
    } else if (_isRegister && AppState().currentUser == null) {
      setState(() => _success =
          'Your student account has been created. If email confirmation is enabled, please verify your email before signing in.');
    } else {
      widget.onAuthenticated(null);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() {
        _error =
            'Enter your email address first to receive a password reset link.';
        _success = null;
      });
      return;
    }
    if (!_emailRegex.hasMatch(email)) {
      setState(() {
        _error = 'Please enter a valid email address first.';
        _success = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });
    final err = await AppState().sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (err != null) {
        _error = err;
      } else {
        _success =
            'If an account exists for $email, a password reset link has been sent.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.topLeft,
              size: 120,
              opacity: 0.65,
            ),
          ),
          const Positioned(
            bottom: 0,
            right: 0,
            child: BotanicalCornerDecoration(
              corner: BotanicalCorner.bottomRight,
              size: 125,
              opacity: 0.65,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: _portal == null
                      ? _buildRoleSelection()
                      : _portal == AuthPortal.student
                          ? _buildStudentAuth()
                          : _buildCounsellorAuth(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        const MindEaseBrandLogo(
          size: 72,
          showWordmark: true,
          showTagline: true,
        ),
        const SizedBox(height: 26),
        const Text(
          'Welcome to your calmer space',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Choose how you would like to continue.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textMid,
          ),
        ),
        const SizedBox(height: 24),
        _roleCard(
          title: "I'm a Student",
          subtitle: 'Explore your wellness journey and find support.',
          icon: Icons.self_improvement_outlined,
          accentColor: AppColors.teal,
          bgColor: Colors.white,
          badgeBg: AppColors.bgGreen,
          borderColor: AppColors.borderGreen,
          onTap: () => _selectPortal(AuthPortal.student),
        ),
        const SizedBox(height: 14),
        _roleCard(
          title: "I'm a Counsellor",
          subtitle: 'Sign in to manage sessions and support students.',
          icon: Icons.health_and_safety_outlined,
          accentColor: AppColors.purple,
          bgColor: Colors.white,
          badgeBg: AppColors.bgPurple,
          borderColor: const Color(0xFFDFD7E6),
          onTap: () => _selectPortal(AuthPortal.counsellor),
        ),
      ],
    );
  }

  Widget _roleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Color bgColor,
    required Color badgeBg,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: accentColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: accentColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStudentAuth() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _backHeader('Choose role'),
        const SizedBox(height: 8),
        const MindEaseBrandLogo(size: 46, showWordmark: true),
        const SizedBox(height: 12),
        if (!_isRegister) ...[
          const Center(child: StudentMeditationIllustration(maxWidth: 135)),
          const SizedBox(height: 8),
        ],
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderGreen),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isRegister ? 'Create Student Account' : 'Student Sign In',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isRegister
                    ? 'Join your private campus mental wellness space'
                    : 'Take a calm moment for your mind and check in today.',
                style: const TextStyle(fontSize: 12, color: AppColors.textMid),
              ),
              const SizedBox(height: 18),
              if (_isRegister) ...[
                _inputLabel('Full Name'),
                _textField(_nameCtrl, 'e.g. Amina Khan'),
                const SizedBox(height: 12),
              ],
              _inputLabel('Email Address'),
              _textField(
                _emailCtrl,
                'student@campus.edu',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _inputLabel('Password'),
              _passwordField(),
              const SizedBox(height: 12),
              if (_isRegister) ...[
                _inputLabel('Department (Optional)'),
                _textField(_deptCtrl, 'e.g. Computer Science'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bgGreen,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderGreen),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _share,
                        onChanged: _loading
                            ? null
                            : (v) => setState(() => _share = v!),
                        activeColor: AppColors.teal,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            'Share my wellness data with my assigned campus counsellor',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF4F6862),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ..._statusMessages(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          _isRegister ? 'Create Account' : 'Sign In',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              if (!_isRegister)
                Center(
                  child: TextButton(
                    onPressed: _loading ? null : _resetPassword,
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(fontSize: 12, color: AppColors.teal),
                    ),
                  ),
                ),
              Center(
                child: TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _isRegister = !_isRegister;
                            _error = null;
                            _success = null;
                          }),
                  child: Text(
                    _isRegister
                        ? 'Already have an account? Sign In'
                        : 'New student? Create Account',
                    style: const TextStyle(fontSize: 12, color: AppColors.teal),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCounsellorAuth() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _backHeader('Choose role'),
        const SizedBox(height: 8),
        const MindEaseBrandLogo(size: 46, showWordmark: true),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFDFD7E6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.bgPurple,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.health_and_safety_outlined,
                      color: AppColors.purple,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Counsellor Sign In',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: AppColors.teal,
                          ),
                        ),
                        Text(
                          'Manage sessions and support assigned students.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMid,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _inputLabel('Counsellor Email'),
              _textField(
                _emailCtrl,
                'counsellor@campus.edu',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _inputLabel('Password'),
              _passwordField(),
              const SizedBox(height: 14),
              ..._statusMessages(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Sign In',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _loading ? null : _resetPassword,
                  child: const Text(
                    'Forgot password?',
                    style: TextStyle(fontSize: 12, color: AppColors.teal),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.bgPurple.withAlpha(140),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFDFD7E6)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.verified_user_outlined,
                        size: 16, color: AppColors.purple),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Counsellor accounts are created and approved by the MindEase administrator. Contact your campus wellness administrator if you need access.',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _backHeader(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: _loading ? null : _backToRoleSelection,
        icon: const Icon(Icons.arrow_back_rounded,
            size: 18, color: AppColors.teal),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.teal,
          ),
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          minimumSize: Size.zero,
        ),
      ),
    );
  }

  List<Widget> _statusMessages() {
    return [
      if (_success != null) ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bgGreen,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderGreen),
          ),
          child: Text(
            _success!,
            style: const TextStyle(fontSize: 12, color: AppColors.teal),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (_error != null) ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.redBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8C8BE)),
          ),
          child: Text(
            _error!,
            style: const TextStyle(fontSize: 12, color: AppColors.redText),
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  Widget _passwordField() {
    return TextField(
      controller: _passwordCtrl,
      obscureText: _obscurePassword,
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: 'Enter your password',
        hintStyle: const TextStyle(fontSize: 12, color: AppColors.textGray),
        filled: true,
        fillColor: const Color(0xFFF9F9F5),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 18,
            color: AppColors.textMid,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.teal),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  Widget _inputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _textField(
    TextEditingController ctrl,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12, color: AppColors.textGray),
        filled: true,
        fillColor: const Color(0xFFF9F9F5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.teal),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
