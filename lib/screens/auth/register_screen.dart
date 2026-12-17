import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/auth_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/legal.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  final bool popOnSuccess;
  const RegisterScreen({super.key, this.popOnSuccess = false});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false, _show = false, _agree = false;

  Future<void> _create() async {
    if (_name.text.trim().isEmpty) return snack(context, 'Geli magacaaga');
    if (_email.text.trim().isEmpty) return snack(context, 'Geli email');
    if (_pass.text.length < 6) return snack(context, 'Password-ku ugu yaraan 6 xaraf');
    if (!_agree) return snack(context, 'Fadlan aqbal Terms of Service iyo Privacy Policy');
    setState(() => _busy = true);
    try {
      await AuthService.signUp(name: _name.text, email: _email.text, phone: _phone.text, password: _pass.text);
      await AuthService.userRef().set({
        'acceptedTermsAt': FieldValue.serverTimestamp(),
        'termsVersion': '2026-12',
      }, SetOptions(merge: true));
      if (!mounted) return;
      snack(context, 'Ku soo dhawoow LOLNYOL 🎉', ok: true);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            const Center(child: LolLogo(size: 72)),
            const SizedBox(height: 20),
            const Text('Create account', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text('Wax kasta hal meel — LOLNYOL', style: TextStyle(color: LC.muted)),
            const SizedBox(height: 22),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Full name', prefixIcon: Icon(Icons.person_outline_rounded)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'Phone (61xxxxxxx)', prefixIcon: Icon(Icons.phone_outlined)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              obscureText: !_show,
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _show = !_show),
                ),
              ),
            ),
            const SizedBox(height: 12),
            AgreeTermsBox(value: _agree, onChanged: (v) => setState(() => _agree = v)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: (_busy || !_agree) ? null : _create,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Text('Sign up'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => LoginScreen(popOnSuccess: widget.popOnSuccess))),
              child: const Text('Account ma leedahay? Login'),
            ),
            const SizedBox(height: 8),
            const LegalFooter(prefix: 'Read our'),
          ],
        ),
      ),
    );
  }
}
