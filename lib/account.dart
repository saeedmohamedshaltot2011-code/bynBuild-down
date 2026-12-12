import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'store.dart';

final GoogleSignIn googleSignIn = GoogleSignIn(scopes: ['email']);

const kExpectedSha1 = '71:15:FF:CE:72:91:AE:7B:46:1E:AE:31:48:8A:68:C8:5A:C4:B9:8C';
const kPackageName = 'com.tasbih.tasbih';

String explainSignInError(Object e) {
  final m = e.toString();
  if (m.contains('ApiException: 10') || m.contains('DEVELOPER_ERROR')) {
    return 'رمز 10: بصمة SHA-1 أو اسم الحزمة غير مطابقين لإعدادات Google Cloud. طابقهما مع القيم في "معلومات الإعداد" أدناه.';
  }
  if (m.contains('ApiException: 12500')) {
    return 'رمز 12500: أكمل شاشة الموافقة (OAuth consent screen) وأضف بريدك ضمن Test users، ثم أعد المحاولة بعد دقائق.';
  }
  if (m.contains('ApiException: 12501') || m.contains('sign_in_canceled')) return '';
  if (m.contains('ApiException: 12502')) return 'عملية دخول جارية، حاول بعد قليل.';
  if (m.contains('ApiException: 7') || m.contains('network_error')) {
    return 'لا يوجد اتصال بالإنترنت.';
  }
  if (m.contains('ApiException: 1:') || m.contains('ApiException: 2:')) {
    return 'خدمات Google Play غير متوفرة أو تحتاج تحديثًا على هذا الجهاز.';
  }
  if (m.contains('ApiException: 8')) return 'خطأ داخلي من خدمات Google، أعد المحاولة لاحقًا.';
  return 'تعذّر تسجيل الدخول: ${m.length > 140 ? m.substring(0, 140) : m}';
}

class LoginPage extends StatefulWidget {
  final Store s;
  const LoginPage(this.s, {super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool busy = false, showInfo = false;
  String? error;

  Future<void> _signIn() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final acc = await googleSignIn.signIn();
      if (acc != null) {
        widget.s.set(() {
          widget.s.signedIn = true;
          widget.s.accountKind = 'google';
          widget.s.userName = acc.displayName ?? '';
          widget.s.userEmail = acc.email;
          widget.s.userPhoto = acc.photoUrl ?? '';
        });
      }
    } catch (e) {
      final msg = explainSignInError(e);
      error = msg.isEmpty ? null : msg;
      if (msg.isNotEmpty) showInfo = true;
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _local() async {
    final r = await showDialog<(String, String)>(
        context: context, builder: (_) => const _LocalDialog());
    if (r != null) {
      widget.s.set(() {
        widget.s.signedIn = true;
        widget.s.accountKind = 'local';
        widget.s.userName = r.$1;
        widget.s.userEmail = r.$2;
        widget.s.userPhoto = '';
      });
    }
  }

  Widget _info(ColorScheme cs) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(220),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('معلومات الإعداد (أدخلها في Google Cloud)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          const Text('اسم الحزمة:', style: TextStyle(fontSize: 11)),
          const SelectableText(kPackageName,
              textDirection: TextDirection.ltr, style: TextStyle(fontSize: 12)),
          const SizedBox(height: 6),
          const Text('بصمة SHA-1:', style: TextStyle(fontSize: 11)),
          const SelectableText(kExpectedSha1,
              textDirection: TextDirection.ltr, style: TextStyle(fontSize: 11)),
          const SizedBox(height: 8),
          const Text(
            'الخطوات:\n'
            '١) افتح console.cloud.google.com وأنشئ مشروعًا.\n'
            '٢) APIs & Services ← OAuth consent screen: أكمل الإعداد وأضف بريدك ضمن Test users.\n'
            '٣) Credentials ← Create credentials ← OAuth client ID ← نوع Android.\n'
            '٤) أدخل اسم الحزمة والبصمة أعلاه واحفظ، ثم انتظر بضع دقائق وأعد المحاولة.',
            style: TextStyle(fontSize: 11, height: 1.6),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Clipboard.setData(const ClipboardData(text: kExpectedSha1)),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('نسخ البصمة'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cs.primary, Color.alphaBlend(cs.tertiary.withAlpha(90), cs.primary), cs.surface],
            stops: const [0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height - 90),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 30),
                  Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withAlpha(35),
                      border: Border.all(color: cs.tertiary, width: 2.5),
                    ),
                    child: Icon(Icons.auto_stories, size: 56, color: cs.onPrimary),
                  ),
                  const SizedBox(height: 22),
                  Text('المسبحة الإلكترونية',
                      style: TextStyle(
                          fontSize: 28, fontWeight: FontWeight.bold, color: cs.onPrimary)),
                  const SizedBox(height: 8),
                  Text('مسبحة وأذكار ومصحف وتفسير وتسميع',
                      style: TextStyle(fontSize: 14, color: cs.onPrimary.withAlpha(220))),
                  const SizedBox(height: 70),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: cs.error, height: 1.5)),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                      onPressed: busy ? null : _signIn,
                      icon: busy
                          ? const SizedBox(
                              width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle, border: Border.all(color: Colors.black26)),
                              child: const Text('G',
                                  style: TextStyle(
                                      color: Color(0xFF4285F4),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                            ),
                      label: const Text('الدخول بحساب Google',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.onPrimary,
                        side: BorderSide(color: cs.onPrimary.withAlpha(180)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                      onPressed: busy ? null : _local,
                      icon: const Icon(Icons.person_outline),
                      label: const Text('إنشاء حساب على هذا الجهاز'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: busy ? null : () => widget.s.set(() => widget.s.skipped = true),
                    child: Text('المتابعة بدون حساب', style: TextStyle(color: cs.onSurfaceVariant)),
                  ),
                  TextButton(
                    onPressed: () => setState(() => showInfo = !showInfo),
                    child: Text(showInfo ? 'إخفاء معلومات الإعداد' : 'معلومات الإعداد',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  ),
                  if (showInfo) _info(cs),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AccountCard extends StatelessWidget {
  final Store s;
  const AccountCard(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final inn = s.signedIn;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withAlpha(190),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cs.tertiary.withAlpha(140)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.account_circle_outlined, color: cs.primary),
                  const SizedBox(width: 8),
                  Text('الحساب',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.primary)),
                ],
              ),
              const SizedBox(height: 12),
              if (inn)
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: cs.primaryContainer,
                      backgroundImage: s.userPhoto.isNotEmpty ? NetworkImage(s.userPhoto) : null,
                      child: s.userPhoto.isEmpty
                          ? Text(s.userName.isEmpty ? '؟' : s.userName.substring(0, 1),
                              style: TextStyle(fontSize: 22, color: cs.onPrimaryContainer))
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.userName.isEmpty ? 'مستخدم Google' : s.userName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text(s.userEmail,
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                          if (s.accountKind == 'local')
                            Text('حساب محلي على هذا الجهاز',
                                style: TextStyle(fontSize: 11, color: cs.tertiary)),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Text('أنت تستخدم التطبيق بدون حساب.',
                    style: TextStyle(color: cs.onSurfaceVariant)),
              const SizedBox(height: 12),
              inn
                  ? OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          await googleSignIn.signOut();
                        } catch (_) {}
                        s.set(() {
                          s.signedIn = false;
                          s.skipped = false;
                          s.userName = '';
                          s.userEmail = '';
                          s.userPhoto = '';
                        });
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('تسجيل الخروج'),
                    )
                  : FilledButton.icon(
                      onPressed: () => s.set(() => s.skipped = false),
                      icon: const Icon(Icons.login),
                      label: const Text('تسجيل الدخول بحساب Google'),
                    ),
            ],
          ),
        );
      },
    );
  }
}

class _LocalDialog extends StatefulWidget {
  const _LocalDialog();
  @override
  State<_LocalDialog> createState() => _LocalDialogState();
}

class _LocalDialogState extends State<_LocalDialog> {
  final name = TextEditingController();
  final email = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('حساب على هذا الجهاز'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(
                labelText: 'الاسم', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
                labelText: 'البريد الإلكتروني (اختياري)', border: OutlineInputBorder()),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            final n = name.text.trim();
            if (n.isEmpty) return;
            Navigator.pop(context, (n, email.text.trim()));
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
