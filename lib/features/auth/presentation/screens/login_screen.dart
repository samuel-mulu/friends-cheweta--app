import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/utils/validators.dart';
import 'package:friends_game_app/core/widgets/app_button.dart';
import 'package:friends_game_app/core/widgets/app_text_field.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/auth/presentation/widgets/auth_layout.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Sign in: phone number and password on the card table, one gold action.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (ref.read(authControllerProvider).loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    TextInput.finishAutofillContext();
    await ref.read(authControllerProvider.notifier).login(phoneNumber: _phone.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    return AuthLayout(
      title: context.l10n.authWelcomeBack,
      subtitle: context.l10n.authSignInSubtitle,
      footer: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(context.l10n.authNewHere, style: AppType.ui(size: 13, color: theme.colorScheme.onSurfaceVariant)),
          ),
          const Expanded(child: Divider()),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: auth.loading ? null : () => context.go('/register'),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(context.l10n.authCreateAnAccount),
          ),
        ),
      ]),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppTextField(
              controller: _phone,
              label: context.l10n.authPhoneNumber,
              hint: '09xx xxx xxx',
              keyboardType: TextInputType.phone,
              prefixIcon: Icons.phone_iphone_rounded,
              validator: Validators.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            AppPasswordField(
              controller: _password,
              validator: Validators.password,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _signIn(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: auth.loading ? null : () => context.push('/forgot-password', extra: _phone.text),
                child: Text(context.l10n.authForgotPassword),
              ),
            ),
            if (auth.error != null) ...[
              AuthError(auth.error!),
              const SizedBox(height: 14),
            ] else
              const SizedBox(height: 6),
            AppButton(label: context.l10n.authSignIn, loading: auth.loading, onPressed: _signIn),
          ]),
        ),
      ),
    );
  }
}
