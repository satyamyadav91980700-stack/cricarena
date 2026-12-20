import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'backend.dart';
import 'models.dart';
import 'ui.dart';
import 'screens.dart';

// Login screen pe wapas (logout / account delete ke baad)
void gotoLogin(BuildContext c) {
  Navigator.of(c).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Root()), (r) => false);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await Firebase.initializeApp(); } catch (_) {}
  runApp(const CricFantasyApp());
}

class CricFantasyApp extends StatelessWidget {
  const CricFantasyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'King11 Fantasy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(primary: gold, secondary: goldSoft, surface: card),
        appBarTheme: const AppBarTheme(backgroundColor: bg, elevation: 0, centerTitle: false,
          titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
      home: const SplashScreen(),
    );
  }
}

// ---------------- SPLASH ----------------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Root()));
    });
  }

  @override
  void dispose() { _t?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1330), bg, Color(0xFF060A18)])),
        child: Stack(children: [
          Positioned(bottom: 0, right: -40, child: IgnorePointer(child: Opacity(opacity: 0.92,
            child: Image.asset('assets/images/splash_batsman.png', height: 460, fit: BoxFit.contain)))),
          SafeArea(child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: const [
            LogoTile(size: 96),
            SizedBox(height: 26),
            Text('CRIC', style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 30, letterSpacing: 8)),
            SizedBox(height: 2),
            Text('FANTASY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 30, letterSpacing: 8)),
            SizedBox(height: 12),
            Text('PLAY · CREATE · WIN', style: TextStyle(color: muted, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 3)),
            SizedBox(height: 34),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.circle, color: gold, size: 8),
              SizedBox(width: 6),
              Icon(Icons.circle, color: Color(0x55F5C542), size: 8),
              SizedBox(width: 6),
              Icon(Icons.circle, color: Color(0x2AF5C542), size: 8),
            ]),
            SizedBox(height: 16),
            Text('FREE TO PLAY', style: TextStyle(color: muted, fontWeight: FontWeight.w700, fontSize: 10, letterSpacing: 2)),
          ]))),
        ])));
  }
}

// ---------------- ROOT ----------------
class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  final Backend b = getBackend();
  bool _checked = false;

  @override
  void initState() { super.initState(); _boot(); }
  Future<void> _boot() async {
    // firebase mode: pehle saved login session check karo
    if (b is FirebaseBackend) {
      try { user = await (b as FirebaseBackend).restoreSession(); } catch (_) { user = null; }
    }
    // demo mode: auto sign-in ek demo user se, taaki app turant chale
    if (b is MockBackend) {
      user = await b.signIn('demo@cricarena.app', 'demo1234');
    }
    if (mounted) setState(() => _checked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: gold)));
    }
    if (user == null) return const LoginScreen();
    return const HomeShell();
  }
}

// Firebase ke technical errors ko simple Hindi message me convert karo
String friendlyAuthError(Object e, bool isLogin) {
  final s = '$e';
  if (s.contains('EMAIL_NOT_FOUND') || s.contains('invalid-credential') || s.contains('INVALID_LOGIN_CREDENTIALS') || s.contains('INVALID_PASSWORD') || s.contains('USER_NOT_FOUND') || s.contains('user-not-found') || s.contains('wrong-password')) {
    return 'Email ya password galat hai. Sahi password daalo, ya naya account banao.';
  }
  if (s.contains('EMAIL_EXISTS') || s.contains('email-already-in-use')) {
    return 'Ye email pe account already bana hua hai. Login karo, ya dusra email try karo.';
  }
  if (s.contains('WEAK_PASSWORD') || s.contains('weak-password')) {
    return 'Password kam se kam 6 characters ka rakho.';
  }
  if (s.contains('INVALID_EMAIL') || s.contains('invalid-email')) {
    return 'Email galat format me hai. Sahi email daalo.';
  }
  if (s.contains('TOO_MANY_ATTEMPTS') || s.contains('too-many-requests')) {
    return 'Bahut zyada try ho gaya. Thodi der baad try karo.';
  }
  if (s.contains('NETWORK') || s.contains('SocketException') || s.contains('TimeoutException') || s.contains('ClientException') || s.contains('Failed host lookup')) {
    return 'Internet nahi chal raha. Connection check karke dobara try karo.';
  }
  return 'Kuch galat ho gaya. Dobara try karo.';
}

// ---------------- LOGIN ----------------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _mode = 'email'; // phone | email
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _isLogin = true, _busy = false, _otpSent = false, _consent = false;
  String? _err, _verifyId;

  Future<void> _afterAuth() async {
    user = await (getBackend() as FirebaseBackend).afterNativeAuth();
    if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
  }

  Future<void> _sendOtp() async {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) { setState(() => _err = 'Poora 10 digit number likho'); return; }
    setState(() { _busy = true; _err = null; });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+91$digits',
        timeout: const Duration(seconds: 60),
        verificationCompleted: (cred) async {
          try {
            await FirebaseAuth.instance.signInWithCredential(cred);
            await _afterAuth();
          } catch (e) { if (mounted) setState(() { _busy = false; _err = 'Login fail: $e'; }); }
        },
        verificationFailed: (e) {
          if (mounted) setState(() { _busy = false; _err = 'OTP fail: ${e.message}'; });
        },
        codeSent: (id, _) { if (mounted) setState(() { _busy = false; _otpSent = true; _verifyId = id; }); },
        codeAutoRetrievalTimeout: (id) { _verifyId = id; },
      );
    } catch (e) {
      if (mounted) setState(() { _busy = false; _err = 'OTP fail: $e'; });
    }
  }

  Future<void> _verifyOtp() async {
    if (_code.text.trim().length < 6) { setState(() => _err = '6 digit OTP daalo'); return; }
    setState(() { _busy = true; _err = null; });
    try {
      final cred = PhoneAuthProvider.credential(verificationId: _verifyId!, smsCode: _code.text.trim());
      await FirebaseAuth.instance.signInWithCredential(cred);
      await _afterAuth();
    } catch (e) {
      setState(() => _err = 'OTP galat hai, dobara try karo');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _forgotPass() async {
    if (_email.text.trim().isEmpty) { setState(() => _err = 'Pehle apna email likho'); return; }
    setState(() { _busy = true; _err = null; });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _email.text.trim());
      setState(() => _err = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reset link email pe bhej diya - apna inbox kholo')));
      }
    } catch (e) {
      setState(() => _err = 'Reset fail: ye email se account nahi bana hoga');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _go() async {
    setState(() { _busy = true; _err = null; });
    final b = getBackend();
    try {
      AppUser? u;
      if (_isLogin) {
        u = await b.signIn(_email.text.trim(), _pass.text);
      } else if (!_consent) {
        setState(() { _busy = false; _err = 'Pehle Terms & Privacy Policy accept karo'; });
        return;
      } else {
        u = await b.signUp(_email.text.trim(), _pass.text, _name.text.trim().isEmpty ? _email.text.split('@')[0] : _name.text.trim());
      }
      user = u;
      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
      }
    } catch (e) {
      setState(() => _err = friendlyAuthError(e, _isLogin));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1330), bg, Color(0xFF060A18)])),
        child: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 16),
            const Center(child: LogoTile(size: 84)),
            const SizedBox(height: 20),
            const Center(child: Text('CRIC', style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 26, letterSpacing: 8))),
            const SizedBox(height: 2),
            const Center(child: Text('FANTASY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 26, letterSpacing: 8))),
            const SizedBox(height: 10),
            const Center(child: Text('PLAY · CREATE · WIN', style: TextStyle(color: muted, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 3))),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _modeChip('Email', 'email'),
              const SizedBox(width: 10),
              _modeChip('Phone OTP', 'phone'),
            ]),
            const SizedBox(height: 14),
            if (_mode == 'phone' && !_otpSent) ...[
              _field(TextField(controller: _phone, keyboardType: TextInputType.phone,
                decoration: const InputDecoration(prefixText: '+91 ', prefixStyle: TextStyle(color: gold, fontWeight: FontWeight.w800),
                  hintText: 'Mobile number', border: InputBorder.none, hintStyle: TextStyle(color: Colors.white38)))),
              const SizedBox(height: 18),
              GoldButton(_busy ? 'OTP bhej rahe hain...' : 'OTP Bhejo', onTap: _busy ? null : _sendOtp, h: 50),
            ] else if (_mode == 'phone' && _otpSent) ...[
              Text('OTP bhej diya ${_phone.text} pe SMS se', style: const TextStyle(color: muted, fontSize: 12), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              _field(TextField(controller: _code, keyboardType: TextInputType.number, maxLength: 6,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, letterSpacing: 12, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(hintText: '- - - - - -', border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.white24), counterText: ''))),
              const SizedBox(height: 14),
              GoldButton(_busy ? 'Check kar rahe hain...' : 'OTP Verify Karo', onTap: _busy ? null : _verifyOtp, h: 50),
              TextButton(onPressed: _busy ? null : () => setState(() => _otpSent = false),
                child: const Text('Number badalna hai?', style: TextStyle(color: muted))),
            ] else ...[
              _field(TextField(controller: _name, decoration: const InputDecoration(hintText: 'Tumhara naam',
                border: InputBorder.none, hintStyle: TextStyle(color: Colors.white38))), show: !_isLogin),
              _field(TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Email', border: InputBorder.none, hintStyle: TextStyle(color: Colors.white38)))),
              _field(TextField(controller: _pass, obscureText: true,
                decoration: const InputDecoration(hintText: 'Password', border: InputBorder.none, hintStyle: TextStyle(color: Colors.white38)))),
              if (!_isLogin) Container(margin: const EdgeInsets.only(top: 12), child: Row(children: [
                SizedBox(width: 24, height: 24, child: Checkbox(value: _consent, activeColor: gold,
                  onChanged: (v) => setState(() => _consent = v ?? false))),
                const SizedBox(width: 4),
                Expanded(child: GestureDetector(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
                  child: const Text('Main Terms & Privacy Policy se agree karta hu', style: TextStyle(color: muted, fontSize: 12))))])),
              const SizedBox(height: 18),
              GoldButton(_busy ? 'Ruko...' : (_isLogin ? 'Login' : 'Account Banao'), onTap: _busy ? null : _go, h: 50),
              TextButton(onPressed: () => setState(() { _isLogin = !_isLogin; _err = null; }),
                child: Text(_isLogin ? 'Naya account? Yahan banao' : 'Pehle se account hai? Login', style: const TextStyle(color: muted))),
              TextButton(onPressed: _busy ? null : _forgotPass,
                child: const Text('Password bhul gaye? Reset link bhejo', style: TextStyle(color: gold))),
            ],
            if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF5A5A), fontSize: 12), textAlign: TextAlign.center)),
          ]))))));
  }

  Widget _modeChip(String label, String val) => GestureDetector(
    onTap: () => setState(() { _mode = val; _err = null; _otpSent = false; }),
    child: Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(color: _mode == val ? gold : const Color(0xFF101B3E), borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _mode == val ? gold : cardBorder)),
      child: Text(label, style: TextStyle(color: _mode == val ? Colors.black : Colors.white70, fontWeight: FontWeight.w800, fontSize: 13))));

  Widget _field(Widget child, {bool show = true}) => show ? Container(
    margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: BoxDecoration(color: const Color(0xFF101B3E), borderRadius: BorderRadius.circular(14),
      border: Border.all(color: cardBorder)), child: child) : const SizedBox.shrink();
}

// ================= PRIVACY POLICY =================
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    const items = [
      ('Kya data save hota hai', 'Tumhara naam, email aur wallet balance King11 ke server (Google Firebase) pe safe rehta hai. Teams aur contest entries bhi wahi save hoti hain.'),
      ('Password ki security', 'Password Google ke system me encrypt karke rakha jata hai. Kisi ko nahi dikhta, humein bhi nahi.'),
      ('Data kabhi becha nahi jata', 'Tumhara data kisi ko becha ya share nahi kiya jata. Sirf app chalane ke liye use hota hai.'),
      ('Account delete ka right', 'Profile me "Account Delete" option hai. Dabate hi tumhara account aur data server se delete ho jata hai.'),
      ('Paise ka hisaab', 'Wallet ka har transaction record hota hai. Withdraw aur Add Money request admin approval ke baad process hoti hai.'),
      ('Sawal?', 'App ke Profile section me Help & Support se puchho.'),
    ];
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        for (final it in items) Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: cardBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(it.$1, style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(height: 6),
            Text(it.$2, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
          ])),
      ]));
  }
}
