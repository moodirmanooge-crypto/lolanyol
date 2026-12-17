import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/collections.dart';
import '../core/theme.dart';
import '../core/utils.dart';

/// Link web → app-ka gudihiisa (Safari View / Chrome Custom Tab)
Future<void> openLink(BuildContext context, String url) async {
  try {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
    if (!ok && context.mounted) snack(context, url);
  } catch (_) {
    if (context.mounted) snack(context, url);
  }
}

/// Email · WhatsApp · Call
Future<void> openExternal(BuildContext context, Uri uri) async {
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) snack(context, uri.toString());
  } catch (_) {
    if (context.mounted) snack(context, uri.toString());
  }
}

Future<void> openTerms(BuildContext c) => openLink(c, AppConfig.termsUrl);
Future<void> openPrivacy(BuildContext c) => openLink(c, AppConfig.privacyUrl);

Future<void> emailSupport(BuildContext c, {String subject = 'LOLNYOL Support'}) => openExternal(
    c, Uri(scheme: 'mailto', path: AppConfig.supportEmail, queryParameters: {'subject': subject}));

Future<void> whatsappSupport(BuildContext c) => openExternal(
    c, Uri.parse('https://wa.me/${AppConfig.supportWhatsApp}?text=${Uri.encodeComponent('Salaan LOLNYOL Support, ')}'));

Future<void> callSupport(BuildContext c) => openExternal(c, Uri(scheme: 'tel', path: AppConfig.supportPhone));

/// "By continuing you agree to the Terms of Service and Privacy Policy"
class LegalFooter extends StatelessWidget {
  final String prefix;
  final bool showSupport;
  const LegalFooter({super.key, this.prefix = 'By continuing, you agree to our', this.showSupport = true});

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(color: LC.burgundy, fontWeight: FontWeight.w800, decoration: TextDecoration.underline);
    return Column(children: [
      Text.rich(
        TextSpan(
          style: const TextStyle(color: LC.muted, fontSize: 12.5, height: 1.5),
          children: [
            TextSpan(text: '$prefix '),
            TextSpan(text: 'Terms of Service', style: link, recognizer: TapGestureRecognizer()..onTap = () => openTerms(context)),
            const TextSpan(text: ' and '),
            TextSpan(text: 'Privacy Policy', style: link, recognizer: TapGestureRecognizer()..onTap = () => openPrivacy(context)),
            const TextSpan(text: '.'),
          ],
        ),
        textAlign: TextAlign.center,
      ),
      if (showSupport)
        TextButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
          icon: const Icon(Icons.support_agent_rounded, size: 18, color: LC.burgundy),
          label: const Text('Need help? Contact Support', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
    ]);
  }
}

/// ☑ I agree to the Terms of Service and Privacy Policy
class AgreeTermsBox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const AgreeTermsBox({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const link = TextStyle(color: LC.burgundy, fontWeight: FontWeight.w800, decoration: TextDecoration.underline);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 28,
            height: 28,
            child: Checkbox(
              value: value,
              activeColor: LC.burgundy,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              onChanged: (v) => onChanged(v == true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(color: LC.black, fontSize: 13.5, height: 1.45),
                  children: [
                    const TextSpan(text: 'I agree to the LOLNYOL '),
                    TextSpan(text: 'Terms of Service', style: link, recognizer: TapGestureRecognizer()..onTap = () => openTerms(context)),
                    const TextSpan(text: ' and '),
                    TextSpan(text: 'Privacy Policy', style: link, recognizer: TapGestureRecognizer()..onTap = () => openPrivacy(context)),
                    const TextSpan(text: '. I am 18 years or older.'),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// 🎧 HELP & SUPPORT — waa la arki karaa xataa login la'aan
class SupportScreen extends StatelessWidget {
  final bool seller;
  const SupportScreen({super.key, this.seller = false});

  static const _faq = [
    ('How do I place an order?',
        'Open a product, tap Add to Cart or Buy Now, then go to Cart → Checkout. Choose Delivery or Pickup and your payment method, then tap Place Order.'),
    ('How do I pay?',
        'You can pay with Cash on Delivery or mobile money (EVC Plus, Zaad, eDahab, Sahal, Premier Wallet). LOLNYOL never asks for your PIN.'),
    ('How do I track my order?',
        'Go to Account → My Orders. You will also receive a notification when the store approves, ships or delivers your order.'),
    ('Can I cancel an order?',
        'Yes. While an order is Pending you can cancel it from My Orders. After it is approved, contact the store or LOLNYOL Support.'),
    ('How do I delete my account?',
        'Go to Account → Delete account, enter your password and confirm. Your account, cart and wishlist are deleted immediately. You can also email us to request deletion.'),
    ('How can I sell on LOLNYOL?',
        'Contact LOLNYOL Support. After your store is registered you will receive a Merchant Code and password to log in to the Seller Center.'),
  ];

  @override
  Widget build(BuildContext context) {
    Widget contact(IconData i, String t, String s, Color c, VoidCallback onTap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.withValues(alpha: 0.35)),
              ),
              child: Column(children: [
                CircleAvatar(radius: 22, backgroundColor: c.withValues(alpha: 0.12), child: Icon(i, color: c)),
                const SizedBox(height: 8),
                Text(t, style: const TextStyle(fontWeight: FontWeight.w900)),
                Text(s, style: const TextStyle(color: LC.muted, fontSize: 11.5), textAlign: TextAlign.center),
              ]),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(seller ? 'Sell on LOLNYOL' : 'Help & Support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(gradient: LC.burgundyGrad, borderRadius: BorderRadius.circular(22)),
            child: const Row(children: [
              Icon(Icons.support_agent_rounded, color: Colors.white, size: 44),
              SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('How can we help?', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                  Text('Sideen kuu caawin karnaa? We usually reply within a few hours.',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            contact(Icons.chat_rounded, 'WhatsApp', 'Chat with us', LC.green, () => whatsappSupport(context)),
            const SizedBox(width: 10),
            contact(Icons.mail_rounded, 'Email', AppConfig.supportEmail, LC.burgundy,
                () => emailSupport(context, subject: seller ? 'Become a LOLNYOL seller' : 'LOLNYOL Support')),
            const SizedBox(width: 10),
            contact(Icons.call_rounded, 'Call', AppConfig.supportPhone, LC.orange, () => callSupport(context)),
          ]),
          if (seller) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: LC.orangeSoft, borderRadius: BorderRadius.circular(18)),
              child: const Text(
                '1. Contact LOLNYOL Support (WhatsApp / Email)\n'
                '2. We register your store and products category\n'
                '3. You receive a Merchant Code + Password\n'
                '4. Log in to Seller Center and add your products 🚀',
                style: TextStyle(height: 1.6, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text('Frequently asked questions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          for (final f in _faq)
            Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: LC.line)),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  iconColor: LC.burgundy,
                  title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [Text(f.$2, style: const TextStyle(color: Color(0xFF444448), height: 1.5))],
                ),
              ),
            ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: LC.line)),
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.description_outlined, color: LC.burgundy),
                title: const Text('Terms of Service', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => openTerms(context),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined, color: LC.burgundy),
                title: const Text('Privacy Policy', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => openPrivacy(context),
              ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.person_remove_outlined, color: LC.red),
                title: const Text('How to delete your account', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => openLink(context, AppConfig.deleteAccountUrl),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          const Center(child: Text('LOLNYOL · Mogadishu, Somalia', style: TextStyle(color: LC.muted, fontSize: 12))),
        ],
      ),
    );
  }
}
