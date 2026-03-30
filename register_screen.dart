import 'package:flutter/material.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  static const Color brandYellow = Color(0xFFFFD400);
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  bool _obscurePassword = true;
  bool _loading = false;

  // Overlay entry for top toast/snackbar
  OverlayEntry? _currentOverlay;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _removeCurrentOverlay();
    super.dispose();
  }

  void _removeCurrentOverlay() {
    try {
      _currentOverlay?.remove();
    } catch (_) {}
    _currentOverlay = null;
  }

  /// Show a top toast-like message using OverlayEntry.
  /// Supply isError = false for success (green), true for errors (yellow/red).
  void _showTopMessage(String message,
      {bool isError = true, Duration duration = const Duration(seconds: 3)}) {
    _removeCurrentOverlay();
    final media = MediaQuery.of(context);
    final topPadding = media.padding.top;

    final overlay = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: topPadding + 12,
          left: 16,
          right: 16,
          child: Material(
            color: Colors.transparent,
            child: _TopToastWidget(
              message: message,
              isError: isError,
            ),
          ),
        );
      },
    );

    _currentOverlay = overlay;
    Overlay.of(context)?.insert(overlay);

    Future.delayed(duration, () {
      if (_currentOverlay == overlay) {
        _removeCurrentOverlay();
      }
    });
  }

  void _onRegister() {
    final name = _username.text.trim();
    final email = _email.text.trim();
    final pass = _password.text.trim();

    // If any required field missing -> generic required-fields message
    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      _showTopMessage('Please fill the required fields', isError: true);
      return;
    }

    // Username length
    if (name.length < 3) {
      _showTopMessage('Username must be at least 3 characters', isError: true);
      return;
    }

    // Email validity (keep previous rule that it must end with @gmail.com)
    if (!email.endsWith('@gmail.com')) {
      _showTopMessage('Invalid email. Use a valid @gmail.com address', isError: true);
      return;
    }

    // Password length
    if (pass.length < 8) {
      _showTopMessage('Password must be at least 8 characters', isError: true);
      return;
    }

    // All validations passed -> simulate register
    setState(() => _loading = true);

    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _loading = false);
      _showTopMessage('Registered successfully!', isError: false);

      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/login');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color screenBg = Colors.white;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: screenBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  SizedBox(
                    height: size.height * 0.23,
                    child: Container(
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/images/bee_login.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Already have an account? ',
                          style: TextStyle(color: Colors.black87)),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, '/login'),
                        child: const Text('Login',
                            style: TextStyle(
                                color: brandYellow,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _inputField(_username, 'Username', Icons.person_outline),
                        const SizedBox(height: 14),

                        _inputField(_email, 'Email', Icons.email_outlined,
                            inputType: TextInputType.emailAddress),
                        const SizedBox(height: 14),

                        Container(
                          decoration: _inputBoxDecoration(),
                          child: TextFormField(
                            controller: _password,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              contentPadding: const EdgeInsets.all(14),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility),
                                onPressed: () =>
                                    setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _onRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: brandYellow,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _loading
                                ? const CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2)
                                : const Text('REGISTER',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField(TextEditingController controller, String hint, IconData icon,
      {TextInputType? inputType}) {
    return Container(
      decoration: _inputBoxDecoration(),
      child: TextFormField(
        controller: controller,
        keyboardType: inputType,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          prefixIcon: Icon(icon),
          contentPadding: const EdgeInsets.all(14),
        ),
      ),
    );
  }

  BoxDecoration _inputBoxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, 2),
            blurRadius: 6)
      ],
      border: Border.all(color: Colors.grey.shade300),
    );
  }
}

class _TopToastWidget extends StatefulWidget {
  final String message;
  final bool isError;

  const _TopToastWidget({required this.message, required this.isError});

  @override
  State<_TopToastWidget> createState() => _TopToastWidgetState();
}

class _TopToastWidgetState extends State<_TopToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _offsetAnim;
  late final Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
    _offsetAnim = Tween<Offset>(begin: const Offset(0, -0.25), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _opacityAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.reverse();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isError ? Colors.yellow.shade300 : Colors.green.shade300;
    return SlideTransition(
      position: _offsetAnim,
      child: FadeTransition(
        opacity: _opacityAnim,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 10, offset: const Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
                ),
              ),
              GestureDetector(
                onTap: () {
                  _ctrl.reverse();
                },
                child: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
