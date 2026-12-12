import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'account.dart';
import 'settings.dart';
import 'store.dart';

const supportPhone = '01014059030';
const whatsappLink = 'https://wa.me/201014059030';

class MorePage extends StatelessWidget {
  final Store s;
  const MorePage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المزيد'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AccountCard(s),
          const SizedBox(height: 14),
          const _Contact(
            icon: Icons.support_agent,
            title: 'دعم التطبيق',
            text: 'للدعم الفني والاستفسارات والإبلاغ عن أي مشكلة في التطبيق.',
          ),
          const SizedBox(height: 14),
          const _Contact(
            icon: Icons.chat_bubble_outline,
            title: 'تواصل معنا',
            text: 'لإرسال اقتراحاتك وملاحظاتك تواصل معنا على الرقم.',
          ),
          const SizedBox(height: 14),
          _Tile(
            Icons.settings_outlined,
            'الإعدادات',
            'الصوت والاهتزاز والمظهر',
            () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => SettingsPage(s))),
          ),
          const SizedBox(height: 10),
          const _Tile(Icons.info_outline, 'عن التطبيق', 'المسبحة الإلكترونية • الإصدار 1.7.0', null),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final VoidCallback? onTap;
  const _Tile(this.icon, this.title, this.sub, this.onTap);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest.withAlpha(170),
      borderRadius: BorderRadius.circular(22),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        leading: Icon(icon, color: cs.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sub),
        trailing: onTap == null ? null : const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}

class _Contact extends StatelessWidget {
  final IconData icon;
  final String title, text;
  const _Contact({required this.icon, required this.title, required this.text});

  Future<void> _open(BuildContext c, Uri u) async {
    var ok = false;
    try {
      ok = await launchUrl(u, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('تعذّر فتح التطبيق')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [cs.primary, Color.alphaBlend(cs.tertiary.withAlpha(110), cs.primary)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(color: cs.primary.withAlpha(60), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: cs.onPrimary),
              const SizedBox(width: 10),
              Text(title,
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold, color: cs.onPrimary)),
            ],
          ),
          const SizedBox(height: 8),
          Text(text, style: TextStyle(fontSize: 13, height: 1.6, color: cs.onPrimary.withAlpha(220))),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(35),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                supportPhone,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 24,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                    color: cs.onPrimary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: cs.onPrimary, foregroundColor: cs.primary),
                onPressed: () => _open(context, Uri(scheme: 'tel', path: supportPhone)),
                icon: const Icon(Icons.call),
                label: const Text('اتصال'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: cs.onPrimary, foregroundColor: cs.primary),
                onPressed: () => _open(context, Uri.parse(whatsappLink)),
                icon: const Icon(Icons.chat),
                label: const Text('واتساب'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: cs.onPrimary, side: BorderSide(color: cs.onPrimary)),
                onPressed: () {
                  Clipboard.setData(const ClipboardData(text: supportPhone));
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('تم نسخ الرقم')));
                },
                icon: const Icon(Icons.copy),
                label: const Text('نسخ'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
