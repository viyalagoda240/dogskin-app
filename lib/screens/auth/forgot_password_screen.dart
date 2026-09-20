import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

/// Step 1: enter email -> code is emailed. Step 2: code + new password.
class ForgotPasswordScreen extends StatefulWidget {
  final String email;
  const ForgotPasswordScreen({super.key, this.email = ''});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (V.email(_email.text) != null) return showSnack(context, 'Enter a valid email', error: true);
    try {
      await context.read<AuthProvider>().forgotPassword(_email.text);
      if (!mounted) return;
      setState(() => _codeSent = true);
      showSnack(context, 'If this email has an account, a code was sent.');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    try {
      await context.read<AuthProvider>().resetPassword(_email.text, _code.text, _password.text);
      if (!mounted) return;
      showSnack(context, 'Password changed. Please sign in.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextFormField(
                controller: _email,
                enabled: !_codeSent,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                validator: V.email,
              ),
              const SizedBox(height: 16),
              if (!_codeSent)
                BusyButton(label: 'Send reset code', onPressed: _sendCode)
              else ...[
                TextFormField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: '6-digit code', counterText: '', prefixIcon: Icon(Icons.pin_outlined)),
                  validator: V.code,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password', prefixIcon: Icon(Icons.lock_outline),
                      helperText: 'At least 8 characters, with a letter and a number'),
                  validator: V.password,
                ),
                const SizedBox(height: 24),
                BusyButton(label: 'Change password', onPressed: _reset),
                TextButton(onPressed: _sendCode, child: const Text('Send the code again')),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
