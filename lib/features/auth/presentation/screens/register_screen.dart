import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/utils/validators.dart';
import 'package:friends_game_app/core/widgets/app_button.dart';
import 'package:friends_game_app/core/widgets/app_text_field.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/auth/presentation/widgets/auth_layout.dart';
import 'package:friends_game_app/features/auth/presentation/widgets/sms_verification_fields.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Create an account: name, phone (SMS code), password — on the card table.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _requested = false;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    setState(() => _submitted = true);
    await ref.read(authControllerProvider.notifier).register(
          fullName: _name.text,
          phoneNumber: _phone.text,
          password: _password.text,
          otp: _code.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final error = _submitted ? auth.error : null;
    return AuthLayout(
      title: context.l10n.authCreateAccount,
      subtitle: context.l10n.authCreateAccountSubtitle,
      onBack: () => context.go('/login'),
      footer: TextButton(
        onPressed: () => context.go('/login'),
        child: Text(context.l10n.authHaveAccount),
      ),
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppTextField(
              controller: _name,
              label: context.l10n.authFullName,
              prefixIcon: Icons.person_outline_rounded,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              validator: (value) => Validators.required(value, label: context.l10n.authFullName),
            ),
            const SizedBox(height: 14),
            SmsVerificationFields(
              phone: _phone,
              code: _code,
              reset: false,
              disabled: auth.loading,
              onRequested: (value) => setState(() {
                _requested = value;
                _submitted = false;
              }),
            ),
            const SizedBox(height: 8),
            AppPasswordField(
              controller: _password,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              validator: Validators.password,
            ),
            const SizedBox(height: 14),
            AppPasswordField(
              controller: _confirm,
              label: context.l10n.authConfirmPassword,
              prefixIcon: null,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              validator: (value) => value != _password.text ? context.l10n.authPasswordsDoNotMatch : Validators.password(value),
            ),
            const SizedBox(height: 18),
            if (error != null) ...[
              AuthError(error),
              const SizedBox(height: 14),
            ],
            AppButton(label: context.l10n.authCreateAccount, loading: auth.loading, onPressed: _requested ? _register : null),
          ]),
        ),
      ),
    );
  }
}
