import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/auth_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/legal.dart';
import 'merchant_login_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  /// true → kadib login dib ugu noqo bogga hore (cart, wishlist…)
  final bool popOnSuccess;
  const LoginScreen({super.key, this.popOnSuccess = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _show = false, _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) return snack(context, 'Geli email (ama Merchant Code) iyo password');
    setState(() => _busy = true);
    try {
      await AuthService.signIn(_email.text, _pass.text);
      if (!mounted) return;
      if (widget.popOnSuccess) {
        Navigator.pop(context);
      } else {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (e) {
      if (mounted) snack(context, AuthService.authError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final e = await askText(context, title: 'Reset password', hint: 'Email-kaaga', initial: _email.text);
    if (e == null || e.trim().isEmpty) return;
    try {
      await AuthService.resetPassword(e);
      if (mounted) snack(context, 'Link-ga reset-ka email-kaaga ayaa loo diray', ok: true);
    } catch (err) {
      if (mounted) snack(context, AuthService.authError(err));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            const Center(child: LolBrandBlock(logo: 84)),
            const SizedBox(height: 32),
            const Text('Welcome back 👋', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text('Ku gal account-kaaga LOLNYOL', style: TextStyle(color: LC.muted)),
            const SizedBox(height: 24),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  hintText: 'Email ama Merchant Code', prefixIcon: Icon(Icons.mail_outline_rounded)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              obscureText: !_show,
              onSubmitted: (_) => _login(),
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _show = !_show),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
            ),
            const SizedBox(height: 4),
            ElevatedButton(
              onPressed: _busy ? null : _login,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Text('Login'),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => RegisterScreen(popOnSuccess: widget.popOnSuccess)),
              ),
              child: const Text('Create new account'),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: LC.burgundySoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.storefront_rounded, color: LC.burgundy),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Ma tahay ganacsade?', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const MerchantLoginScreen())),
                    child: const Text('Merchant Login', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const LegalFooter(),
          ],
        ),
      ),
    );
  }
}
