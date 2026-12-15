import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/portal_button.dart';
import '../../../core/widgets/portal_card.dart';
import '../../../core/widgets/portal_text_field.dart';
import '../application/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    await ref
        .read(authControllerProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (!mounted) return;

    final state = ref.read(authControllerProvider);
    if (state.user != null) {
      context.go(state.user!.role.routePath);
    }
  }

  Future<void> _continueWithDemo() async {
    _emailController.text = 'alex.student@school.edu';
    _passwordController.text = 'preview-password';
    await _submit();
  }

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid email address first.')),
      );
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .sendPasswordResetEmail(email);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 820;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1040 : 480),
              child: wide
                  ? Row(
                      children: [
                        Expanded(child: _BrandPanel()),
                        const SizedBox(width: AppSpacing.xl),
                        Expanded(child: _loginCard(theme, authState)),
                      ],
                    )
                  : _loginCard(theme, authState),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginCard(ThemeData theme, AuthState authState) {
    return PortalCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (MediaQuery.sizeOf(context).width < 820) ...[
              const _BrandMark(),
              const SizedBox(height: AppSpacing.lg),
            ],
            Text('Welcome back', style: theme.textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sign in to see what’s happening in your school.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PortalTextField(
              controller: _emailController,
              label: 'School email',
              hint: 'you@school.edu',
              prefixIcon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Enter your school email';
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Enter your password'
                  : null,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: authState.isLoading ? null : _sendPasswordReset,
                child: const Text('Forgot password?'),
              ),
            ),
            if (authState.errorMessage != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  authState.errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (authState.successMessage != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  authState.successMessage!,
                  style: TextStyle(color: theme.colorScheme.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            PortalButton(
              label: 'Sign in',
              icon: Icons.arrow_forward_rounded,
              isLoading: authState.isLoading,
              onPressed: authState.isLoading ? null : _submit,
            ),
            if (!AppConfig.useFirebase) ...[
              const SizedBox(height: AppSpacing.lg),
              PortalButton(
                label: 'Use demo account',
                icon: Icons.science_outlined,
                isLoading: false,
                onPressed: authState.isLoading ? null : _continueWithDemo,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: PortalColors.brand.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: PortalColors.brand.withValues(alpha: .16),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      AppConfig.useFirebase
                          ? 'Your role and access are loaded from your school profile.'
                          : 'Demo accounts use password “preview-password”. '
                                'Try alex.student@school.edu, '
                                'maya.teacher@school.edu, admin@school.edu, '
                                'or linda.parent@school.edu.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 530),
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.colorScheme.primary, PortalColors.brandDeep],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const _BrandMark(inverse: true),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Every milestone,\nin one place.',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'A clearer view of student progress for everyone who helps them grow.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: Colors.white.withValues(alpha: .86),
                ),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.auto_graph_rounded, color: Colors.white),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Progress made visible',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.inverse = false});

  final bool inverse;

  @override
  Widget build(BuildContext context) {
    final color = inverse
        ? Colors.white
        : Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: inverse ? .18 : .1),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(Icons.school_rounded, color: color, size: 26),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            'Student Performance\nPortal',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: inverse ? Colors.white : null, height: 1.2),
          ),
        ),
      ],
    );
  }
}
