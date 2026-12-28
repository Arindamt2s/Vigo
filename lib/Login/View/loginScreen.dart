import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vigo/API/loginReposiratory.dart' hide LoginRepository;
import 'package:vigo/Constants/inspectionColors.dart';
import 'package:vigo/Login/Model/login_reposiratory.dart';
import 'package:vigo/Login/ViewModel/login_bloc.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.repository = const LoginRepository(),
    this.logoAsset = 'assets/images/logo.png',
    this.title = 'Welcome to Vigo',
    this.subtitle = 'Please login to your account',
    this.version,
    this.releaseDate,
  });

  /// Called once after a successful login. Open your next screen here.
  final VoidCallback onLoginSuccess;
  final LoginRepository repository;
  final String logoAsset;
  final String title;
  final String subtitle;
  final String? version;
  final String? releaseDate;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // This screen creates the bloc and closes it, so no provider is needed.
  late final LoginBloc _loginBloc;

  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    _loginBloc = LoginBloc(widget.repository as LoginRepository);
  }

  @override
  void dispose() {
    _loginBloc.close();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email.';
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter a valid email, like name@example.com.';
    }
    return null;
  }

  String? _validatePassword(String? value) =>
      (value == null || value.isEmpty) ? 'Enter your password.' : null;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _loginBloc.add(
      LoginSubmitted(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  void _onStateChanged(BuildContext context, LoginState state) {
    if (state is LoginSuccess) {
      TextInput.finishAutofillContext();
      widget.onLoginSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          // Centres the form, and scrolls when the keyboard is open.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    // Keeps the form a comfortable width on tablets.
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: BlocConsumer<LoginBloc, LoginState>(
                        bloc: _loginBloc,
                        listener: _onStateChanged,
                        builder: (context, state) => _buildForm(state),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(LoginState state) {
    final loading = state is LoginLoading || state is LoginSuccess;
    final errorMessage = state is LoginFailure ? state.message : null;

    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Image.asset(
                widget.logoAsset,
                width: 112,
                height: 112,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                // Shown only if the logo file is missing.
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.account_balance_outlined,
                  size: 88,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 28),
            Semantics(
              header: true,
              child: Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 32),
            if (errorMessage != null) ...[
              _ErrorBanner(message: errorMessage),
              const SizedBox(height: 16),
            ],
            TextFormField(
              key: const Key('login_email'),
              controller: _emailController,
              enabled: !loading,
              validator: _validateEmail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.username],
              style: _inputTextStyle,
              decoration: _inputDecoration(
                label: 'Email',
                icon: Icons.mail_outline,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('login_password'),
              controller: _passwordController,
              enabled: !loading,
              validator: _validatePassword,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.password],
              style: _inputTextStyle,
              decoration: _inputDecoration(
                label: 'Password',
                icon: Icons.lock_outline,
                suffix: IconButton(
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                  color: AppColors.textMuted,
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildLoginButton(loading),
            const SizedBox(height: 28),
            if (widget.version != null)
              Text(
                'Version ${widget.version}',
                textAlign: TextAlign.center,
                style: _footerStyle,
              ),
            if (widget.releaseDate != null) ...[
              const SizedBox(height: 4),
              Text(
                widget.releaseDate!,
                textAlign: TextAlign.center,
                style: _footerStyle,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoginButton(bool loading) {
    return FilledButton(
      key: const Key('login_submit'),
      onPressed: loading ? null : _submit,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        disabledBackgroundColor: AppColors.primary,
        disabledForegroundColor: AppColors.surface,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.surface,
                semanticsLabel: 'Logging in',
              ),
            )
          : const Text('Login'),
    );
  }

  static const _inputTextStyle =
      TextStyle(fontSize: 16, color: AppColors.text);

  static const _footerStyle =
      TextStyle(fontSize: 13, color: AppColors.textMuted);

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color, [double width = 1.2]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 16, color: AppColors.textMuted),
      prefixIcon: Icon(icon, color: AppColors.textMuted),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      enabledBorder: border(AppColors.border),
      disabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.primary, 2),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error, 2),
      errorStyle: const TextStyle(fontSize: 14, color: AppColors.error),
      errorMaxLines: 2,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message,
          style: const TextStyle(
            fontSize: 15,
            height: 1.4,
            color: AppColors.error,
          ),
        ),
      ),
    );
  }
}