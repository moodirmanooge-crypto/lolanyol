import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/auth_service.dart';
import '../../widgets/brand.dart';
import '../../widgets/legal.dart';

/// LOLNYOL SELLER — Merchant Code + Password (admin-ka ayaa bixiya)
class MerchantLoginScreen extends StatefulWidget {
  const MerchantLoginScreen({super.key});

  @override
  State<MerchantLoginScreen> createState() => _MerchantLoginScreenState();
}

class _MerchantLoginScreenState extends State<MerchantLoginScreen> {
  final _code = TextEditingController();
  final _pass = TextEditingController();
  bool _showCode = false, _showPass = false, _busy = false;

  Future<void> _login() async {
    if (_code.text.trim().isEmpty) return snack(context, 'Fadlan geli Merchant Code');
    if (_pass.text.isEmpty) return snack(context, 'Fadlan geli Password');
    setState(() => _busy = true);
    try {
      await AuthService.merchantLogin(_code.text, _pass.text);
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst); // RootGate → MerchantDashboard
    } catch (e) {
      if (mounted) snack(context, '❌ ${AuthService.authError(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LC.burgundy,
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(gradient: LC.burgundyGrad),
              child: SafeArea(
                child: Stack(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                            child: const LolLogo(size: 74),
                          ),
                          const SizedBox(height: 14),
                          const LolWordmark(size: 28, color: Colors.white),
                          const SizedBox(height: 4),
                          const Text('SELLER CENTER',
                              style: TextStyle(color: Colors.white70, letterSpacing: 4, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(26, 30, 26, 24),
                children: [
                  const Text('Merchant Login', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  const Text('Si fudud ugu ganacso LOLNYOL', style: TextStyle(color: LC.muted)),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _code,
                    obscureText: !_showCode,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'Merchant Code (e.g. A1234)',
                      prefixIcon: const Icon(Icons.storefront_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(_showCode ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () => setState(() => _showCode = !_showCode),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pass,
                    obscureText: !_showPass,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      hintText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(_showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () => setState(() => _showPass = !_showPass),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _busy ? null : _login,
                    child: _busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                        : const Text('Login'),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: LC.orangeSoft, borderRadius: BorderRadius.circular(14)),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: LC.orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Code-ka iyo password-ka waxaa ku siinaya LOLNYOL Admin marka dukaankaaga la diiwaangeliyo.',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const LegalFooter(prefix: 'By logging in, you agree to our'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
