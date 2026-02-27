// main.dart
import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(SmartBabyCribApp());
}

// ------------------- Data Service (ESP32) -------------------
class DataService {
  // <<-- REPLACE this with your ESP32 local IP, e.g. "http://192.168.0.45"
  final String baseUrl = "http://192.168.0.45";

  Future<List<Map<String, String>>> fetchAlerts() async {
    try {
      final resp = await http.get(Uri.parse('$baseUrl/alerts')).timeout(Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final List data = jsonDecode(resp.body);
        return data.map<Map<String, String>>((i) => {
          "type": i["type"].toString(),
          "time": i["time"].toString(),
          "status": i["status"].toString()
        }).toList();
      }
    } catch (e) {
      // ignore, return empty
    }
    // fallback empty list
    return [];
  }

  Future<List<Map<String, String>>> fetchHistory() async {
    try {
      final resp = await http.get(Uri.parse('$baseUrl/history')).timeout(Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final List data = jsonDecode(resp.body);
        return data.map<Map<String, String>>((i) => {
          "type": i["type"].toString(),
          "time": i["time"].toString(),
          "status": i["status"].toString()
        }).toList();
      }
    } catch (e) {}
    return [];
  }
}

// ------------------- Main App (Theme Controller) -------------------
class SmartBabyCribApp extends StatefulWidget {
  @override
  State<SmartBabyCribApp> createState() => _SmartBabyCribAppState();
}

class _SmartBabyCribAppState extends State<SmartBabyCribApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _applyAutoTheme();
  }

  void _applyAutoTheme() {
    final hour = DateTime.now().hour;
    if (hour >= 18 || hour < 6) {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.light;
    }
  }

  void _setTheme(bool darkOn) {
    setState(() {
      _themeMode = darkOn ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Baby Crib',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.white,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
      ),
      home: SplashScreen(onThemeChanged: _setTheme),
      // routes could be added if desired
    );
  }
}

// ------------------- Splash Screen -------------------
class SplashScreen extends StatefulWidget {
  final Function(bool) onThemeChanged;
  SplashScreen({required this.onThemeChanged});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // delay -> go to Home
    Future.delayed(Duration(seconds: 3), () {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => HomeScreen(onThemeChanged: widget.onThemeChanged)));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.blueAccent,
        child: Center(
          child: Lottie.asset('assets/anim/baby.json', width: 220, height: 220),
        ),
      ),
    );
  }
}

// ------------------- Home Screen -------------------
class HomeScreen extends StatefulWidget {
  final Function(bool) onThemeChanged;
  HomeScreen({required this.onThemeChanged});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final PageController _pageController =
  PageController(viewportFraction: 0.8, initialPage: 1000);
  int _pageIndex = 0;
  late Timer _sliderTimer;
  late AnimationController _fadeController;
  late Animation<double> _opacityAnim;
  late Animation<Offset> _slideAnim;

  final List<Map<String, String>> features = [
    {
      "title": "Smart Baby Monitoring",
      "desc": "Detects hunger, diaper needs, crying and unsafe positions in real time."
    },
    {
      "title": "Safe Sleep Alerts",
      "desc": "Notifies when baby rolls into unsafe sleeping position."
    },
    {
      "title": "Health Tracking",
      "desc": "Monitors temperature, movement and sleep patterns."
    },
    {
      "title": "Insightful History",
      "desc": "View detailed history of alerts and events over time."
    },
  ];

  String _parentName = "";
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _loadLoginState();
    _loadParentName();
    _startAutoSlide();

    _fadeController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1200),
    );
    _opacityAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(begin: Offset(0, 0.1), end: Offset.zero).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));
    _fadeController.forward();
  }

  Future<void> _loadLoginState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    });
  }

  Future<void> _loadParentName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _parentName = prefs.getString('parentName') ?? "";
    });
  }

  void _startAutoSlide() {
    _sliderTimer = Timer.periodic(Duration(seconds: 4), (_) {
      _pageController.nextPage(
        duration: Duration(milliseconds: 800),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  int _getFeatureIndex(int pageIndex) {
    return pageIndex % features.length;
  }

  @override
  void dispose() {
    _sliderTimer.cancel();
    _pageController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(builder: (context, constraints) {
        return Stack(
          children: [
            // Background
            Container(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/img/homebg.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    // Top Row: Title + Login/Register
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Smart Baby Crib",
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                        blurRadius: 6,
                                        color: Colors.black45,
                                        offset: Offset(1, 1))
                                  ],
                                ),
                              ),
                              SizedBox(height: 6),
                              if (_parentName.isNotEmpty)
                                Text(
                                  "Welcome, $_parentName",
                                  style: TextStyle(color: Colors.white70),
                                ),
                            ],
                          ),
                        ),
                       // if (!_isLoggedIn)
                          Row(
                            children: [
                              _GlowInteractiveButton(
                                icon: Icons.login,
                                color: Colors.blueAccent,
                                onTap: () {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => LoginScreen()));
                                },
                              ),
                              SizedBox(width: 8),
                              _GlowInteractiveButton(
                                icon: Icons.app_registration,
                                color: Colors.green,
                                onTap: () {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              RegistrationScreen()));
                                },
                              ),
                            ],
                          ),
                      ],
                    ),

                    SizedBox(height: 16),

                    // Carousel
                    SlideTransition(
                      position: _slideAnim,
                      child: FadeTransition(
                        opacity: _opacityAnim,
                        child: SizedBox(
                          height: 220,
                          child: PageView.builder(
                            controller: _pageController,
                            onPageChanged: (i) {
                              setState(() => _pageIndex = _getFeatureIndex(i));
                            },
                            itemBuilder: (context, index) {
                              final f = features[_getFeatureIndex(index)];
                              double value = 0.0;
                              if (_pageController.position.haveDimensions) {
                                value = _pageController.page! - index;
                              }

                              double scale =
                              (1 - value.abs() * 0.25).clamp(0.8, 1.0);
                              double angle = (value * 0.2).clamp(-0.2, 0.2);

                              return Center(
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.001)
                                    ..rotateY(angle),
                                  child: Transform.scale(
                                    scale: scale,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 8),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Container(
                                          padding: EdgeInsets.all(18),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(16),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.3),
                                                blurRadius: 12,
                                                offset: Offset(2, 6),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                f['title']!,
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              SizedBox(height: 10),
                                              Text(
                                                f['desc']!,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: Colors.black54,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: 12),

                    // Animated dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(features.length, (i) {
                        final bool active = i == _pageIndex;
                        return AnimatedContainer(
                          duration: Duration(milliseconds: 300),
                          curve: Curves.easeOutBack,
                          margin: EdgeInsets.symmetric(horizontal: 6),
                          width: active ? 16 : 10,
                          height: active ? 16 : 10,
                          decoration: BoxDecoration(
                            color: active ? Colors.blueAccent : Colors.grey,
                            shape: BoxShape.circle,
                          ),
                          child: AnimatedOpacity(
                            duration: Duration(milliseconds: 300),
                            opacity: active ? 1.0 : 0.6,
                            child: Transform.translate(
                              offset: Offset(0, active ? -2 : 0),
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: active ? Colors.blueAccent : Colors.grey,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),

                    SizedBox(height: 16),

                    // Feature list
                    Expanded(
                      child: SlideTransition(
                        position: _slideAnim,
                        child: FadeTransition(
                          opacity: _opacityAnim,
                          child: ListView.builder(
                            itemCount: features.length,
                            padding: EdgeInsets.only(bottom: 16),
                            itemBuilder: (context, idx) {
                              return Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 6,
                                          offset: Offset(2, 3),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Lottie.asset(
                                          _hintAnimForIndex(idx),
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.cover,
                                        ),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                features[idx]['title']!,
                                                style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.black87),
                                              ),
                                              SizedBox(height: 6),
                                              Text(
                                                features[idx]['desc']!,
                                                style: TextStyle(color: Colors.black54),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
      // Dashboard FAB
      floatingActionButton: _isLoggedIn
          ? FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => DashboardScreen()));
        },
        label: Text("Dashboard"),
        icon: Icon(Icons.dashboard),
        backgroundColor: Colors.pinkAccent,
      )
          : null,
    );
  }

  String _hintAnimForIndex(int idx) {
    switch (idx) {
      case 0:
        return 'assets/anim/smart.json';
      case 1:
        return 'assets/anim/alert.json';
      case 2:
        return 'assets/anim/health.json';
      default:
        return 'assets/anim/history.json';
    }
  }
}

// Glow Button (unchanged)
class _GlowInteractiveButton extends StatefulWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _GlowInteractiveButton(
      {required this.icon, required this.color, required this.onTap});

  @override
  State<_GlowInteractiveButton> createState() => _GlowInteractiveButtonState();
}

class _GlowInteractiveButtonState extends State<_GlowInteractiveButton>
    with SingleTickerProviderStateMixin {
  double _scale = 1.0;
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
        vsync: this, duration: Duration(milliseconds: 700))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) => setState(() => _scale = 0.85);
  void _onTapUp(TapUpDetails details) {
    setState(() => _scale = 1.0);
    widget.onTap();
  }

  void _onTapCancel() => setState(() => _scale = 1.0);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedScale(
        scale: _scale,
        duration: Duration(milliseconds: 150),
        curve: Curves.easeOutBack,
        child: AnimatedBuilder(
          animation: _glowController,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: widget.color
                        .withOpacity(0.7 * _glowController.value + 0.3),
                    blurRadius: 16,
                    spreadRadius: 1.5,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(8),
                child: Icon(widget.icon, color: Colors.white, size: 32),
              ),
            );
          },
        ),
      ),
    );
  }
}


// ------------------- Registration Screen -------------------
class RegistrationScreen extends StatefulWidget {
  @override
  _RegistrationScreenState createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  String email = '';
  String password = '';
  String confirmPassword = '';

  final RegExp emailRegex =
  RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$");

  final RegExp passRegex =
  RegExp(r'^(?=.*[A-Za-z])(?=.*\d)(?=.*[^A-Za-z0-9]).{6,}$');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/img/log.png'), // baby background
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Card(
            elevation: 12,
            color: const Color(0xFFE3F2FD), // pastel baby blue
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Unique wave header
                  ClipPath(
                    clipper: RegWaveClipper(),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF90CAF9),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(Icons.app_registration,
                              size: 50, color: Colors.pinkAccent),
                          const SizedBox(height: 8),
                          Text(
                            "Create Account",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey[900],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Registration form
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Email
                          TextFormField(
                            decoration: InputDecoration(
                              labelText: "Email",
                              prefixIcon: const Icon(Icons.email_outlined),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            validator: (val) => val == null ||
                                !emailRegex.hasMatch(val)
                                ? "Enter a valid email"
                                : null,
                            onChanged: (v) => email = v,
                          ),
                          const SizedBox(height: 14),

                          // Password
                          TextFormField(
                            decoration: InputDecoration(
                              labelText: "Password",
                              prefixIcon: const Icon(Icons.lock_outline),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            obscureText: true,
                            validator: (val) => val == null ||
                                !passRegex.hasMatch(val)
                                ? "Min 6 chars, include letters, numbers & special char"
                                : null,
                            onChanged: (v) => password = v,
                          ),
                          const SizedBox(height: 14),

                          // Confirm Password
                          TextFormField(
                            decoration: InputDecoration(
                              labelText: "Confirm Password",
                              prefixIcon:
                              const Icon(Icons.lock_reset_outlined),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            obscureText: true,
                            validator: (val) => val != password
                                ? "Passwords do not match"
                                : null,
                            onChanged: (v) => confirmPassword = v,
                          ),
                          const SizedBox(height: 20),

                          // Register button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.pinkAccent,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: const StadiumBorder(),
                                elevation: 4,
                              ),
                              onPressed: () {
                                if (_formKey.currentState!.validate()) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text("Account created!")),
                                  );
                                  Navigator.pop(context);
                                }
                              },
                              child: const Text(
                                "Register",
                                style: TextStyle(
                                    fontSize: 18, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Back to login
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: const Text(
                              "Already have an account? Login",
                              style: TextStyle(color: Colors.blueGrey),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------- Unique Wave Clipper for Registration -------------------
class RegWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 30);

    var firstControlPoint = Offset(size.width / 3, size.height);
    var firstEndPoint = Offset(size.width / 1.5, size.height - 30);

    var secondControlPoint = Offset(size.width * 0.85, size.height - 60);
    var secondEndPoint = Offset(size.width, size.height - 20);

    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);

    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);

    path.lineTo(size.width, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// ------------------- Login Screen -------------------
class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  String email = '';
  String password = '';
  bool _obscurePassword = true;

  final RegExp emailRegex = RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$");
  final RegExp passRegex = RegExp(r'^(?=.*[A-Za-z])(?=.*\d)(?=.*[^A-Za-z0-9]).{6,}$');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/img/log.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Card(
            elevation: 12,
            color: const Color(0xFFE3F2FD),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  ClipPath(
                    clipper: WaveClipper(),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFBBDEFB),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(Icons.child_care, size: 50, color: Colors.pinkAccent),
                          const SizedBox(height: 8),
                          Text(
                            "Welcome Back!",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey[900],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Form
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Email field
                          TextFormField(
                            decoration: InputDecoration(
                              hintStyle: TextStyle(color: Colors.black),
                              labelText: "Email",
                              prefixIcon: const Icon(Icons.email_outlined),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (val) => val == null || !emailRegex.hasMatch(val)
                                ? "Enter a valid email"
                                : null,
                            onChanged: (v) => email = v,
                          ),
                          const SizedBox(height: 14),

                          // Password field
                          TextFormField(
                            decoration: InputDecoration(
                              labelText: "Password",
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            obscureText: _obscurePassword,
                            validator: (val) => val == null || !passRegex.hasMatch(val)
                                ? "Min 6 chars, include letters, numbers & special char"
                                : null,
                            onChanged: (v) => password = v,
                          ),
                          const SizedBox(height: 18),

                          // Login button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.pinkAccent,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: const StadiumBorder(),
                                elevation: 4,
                              ),
                              onPressed: () async {
                                if (_formKey.currentState!.validate()) {
                                  final prefs = await SharedPreferences.getInstance();
                                  await prefs.setBool('isLoggedIn', true);
                                  await prefs.setString('parentName', 'Parent Name');

                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => HomeScreen(
                                        onThemeChanged: (isDark) {},
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: const Text(
                                "Login",
                                style: TextStyle(fontSize: 18, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Forgot password
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: const Text(
                              "Forgot Password?",
                              style: TextStyle(color: Colors.blueGrey),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Create account
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.blueGrey, width: 1.2),
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RegistrationScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                "Create account",
                                style: TextStyle(fontSize: 16, color: Colors.blueGrey),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// WaveClipper remains same
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 20);

    final firstControlPoint = Offset(size.width / 4, size.height);
    final firstEndPoint = Offset(size.width / 2, size.height - 20);

    final secondControlPoint = Offset(size.width * 3 / 4, size.height - 40);
    final secondEndPoint = Offset(size.width, size.height - 20);

    path.quadraticBezierTo(
      firstControlPoint.dx, firstControlPoint.dy, firstEndPoint.dx, firstEndPoint.dy,
    );
    path.quadraticBezierTo(
      secondControlPoint.dx, secondControlPoint.dy, secondEndPoint.dx, secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// ------------------- Forgot Password Screen -------------------
class ForgotPasswordScreen extends StatefulWidget {
  @override
  _ForgotPasswordScreenState createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  String email = '';

  final RegExp emailRegex =
  RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$");

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/img/forgot.png'), // background
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Card(
            elevation: 12,
            color: const Color(0xFFE3F2FD), // pastel baby blue
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Unique wave header
                  ClipPath(
                    clipper: ForgotWaveClipper(),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF64B5F6), // slightly darker blue
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(Icons.lock_reset,
                              size: 50, color: Colors.pinkAccent),
                          const SizedBox(height: 8),
                          Text(
                            "Forgot Password",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey[900],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Forgot password form
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Email field
                          TextFormField(
                            decoration: InputDecoration(
                              labelText: "Enter your email",
                              prefixIcon: const Icon(Icons.email_outlined),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            validator: (val) => val == null ||
                                !emailRegex.hasMatch(val)
                                ? "Enter a valid email"
                                : null,
                            onChanged: (v) => email = v,
                          ),
                          const SizedBox(height: 20),

                          // Reset button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.pinkAccent,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: const StadiumBorder(),
                                elevation: 4,
                              ),
                              onPressed: () {
                                if (_formKey.currentState!.validate()) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          "Password reset link sent to $email"),
                                    ),
                                  );
                                  Navigator.pop(context);
                                }
                              },
                              child: const Text(
                                "Send Reset Link",
                                style: TextStyle(
                                    fontSize: 18, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Back to login
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: const Text(
                              "Back to Login",
                              style: TextStyle(color: Colors.blueGrey),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------- Unique Wave Clipper for Forgot Password -------------------
class ForgotWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 25);

    var firstControlPoint = Offset(size.width / 4, size.height - 50);
    var firstEndPoint = Offset(size.width / 2, size.height - 25);

    var secondControlPoint = Offset(size.width * 3 / 4, size.height);
    var secondEndPoint = Offset(size.width, size.height - 30);

    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);

    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);

    path.lineTo(size.width, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// ------------------- Dashboard -------------------
class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DataService dataService = DataService();
  List<Map<String, String>> alerts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadLatestAlerts();
  }

  Future<void> _loadLatestAlerts() async {
    setState(() => loading = true);
    alerts = await dataService.fetchAlerts();
    setState(() => loading = false);
  }

  String getAlertAnimation(String type) {
    switch (type) {
      case "Hungry":
        return "assets/anim/hungry.json";
      case "Diaper":
        return "assets/anim/diaper.json";
      case "Sleep":
        return "assets/anim/sleep.json";
      case "Cry":
        return "assets/anim/cry.json";
      default:
        return "assets/anim/baby.json";
    }
  }

  Color getCardColor(String type) {
    switch (type) {
      case "Hungry":
        return Colors.lightBlueAccent.shade100;
      case "Diaper":
        return Colors.tealAccent.shade100;
      case "Sleep":
        return Colors.indigoAccent.shade100;
      case "Cry":
        return Colors.redAccent.shade100;
      default:
        return Colors.blue.shade100;
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = alerts.isNotEmpty ? alerts.first : {
      "type": "Hungry",
      "time": "Just now",
      "status": "New",
    };


    return Scaffold(
      appBar: AppBar(
        title: Text("Dashboard"),
        actions: [
          IconButton(
            icon: Icon(Icons.settings),
            onPressed: () async {
              // open settings
              final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsRootScreen()));
              if (result == 'themeChanged') {
                setState(() {});
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(decoration: BoxDecoration(image: DecorationImage(image: AssetImage('assets/img/reg.png'), fit: BoxFit.cover))),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      color: Colors.white.withOpacity(0.18),
                      child: ListTile(
                        leading: loading
                            ? SizedBox(width: 50, height: 50, child: CircularProgressIndicator())
                            : (latest != null ? Lottie.asset(getAlertAnimation(latest['type']!), width: 50) : Icon(Icons.info_outline, size: 50, color: Colors.white)),
                        title: Text(
                          latest != null ? "Baby Status: ${latest['type']}" : "No Alerts Yet",
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        subtitle: Text(latest != null ? "Time: ${latest['time']}" : "", style: TextStyle(color: Colors.white70)),
                        trailing: latest != null
                            ? Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: latest['status'] == "New" ? Colors.redAccent : Colors.green,
                              borderRadius: BorderRadius.circular(12)),
                          child: Text(latest['status']!, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        )
                            : null,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlertsScreen())),
                        icon: Icon(Icons.notifications),
                        label: Text("Alerts"),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HistoryScreen())),
                        icon: Icon(Icons.history),
                        label: Text("History"),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                ElevatedButton(
                    onPressed: _loadLatestAlerts,
                    child: Text("Refresh Alerts")),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------- Alerts Screen -------------------
class AlertsScreen extends StatelessWidget {
  // ✅ Direct alert data with images
  final List<Map<String, String>> alerts = [
    {
      "type": "Hungry",
      "time": "2:30 PM",
      "status": "New",
      "image": "assets/img/hungry.png",
    },
    {
      "type": "Cry",
      "time": "1:30 PM",
      "status": "Seen",
      "image": "assets/img/cry.png",
    },
    {
      "type": "Hungry",
      "time": "10:45 AM",
      "status": "Seen",
      "image": "assets/img/hungry.png",
    },
    {
      "type": "Diaper",
      "time": "09:15 AM",
      "status": "Seen",
      "image": "assets/img/diaper.png",
    },
    {
      "type": "Cry",
      "time": "Yesterday 11:30 PM",
      "status": "Seen",
      "image": "assets/img/cry.png",
    },
    {
      "type": "Hungry",
      "time": "Yesterday 08:10 PM",
      "status": "Seen",
      "image": "assets/img/hungry.png",
    },
    {
      "type": "Diaper",
      "time": "Yesterday 07:40 PM",
      "status": "Seen",
      "image": "assets/img/diaper.png",
    },
    {
      "type": "Cry",
      "time": "Yesterday 06:20 PM",
      "status": "Seen",
      "image": "assets/img/cry.png",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Alerts")),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/img/homebg.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          alerts.isEmpty
              ? Center(
            child: Text(
              "No Alerts Yet!",
              style: TextStyle(color: Colors.white),
            ),
          )
              : ListView.builder(
            padding: EdgeInsets.all(12),
            itemCount: alerts.length,
            itemBuilder: (context, index) {
              final a = alerts[index];
              return Card(
                color: Colors.white.withOpacity(0.14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: Image.asset(
                    a['image']!,
                    width: 50,
                    height: 50,
                    fit: BoxFit.contain,
                  ),
                  title: Text(
                    a['type']!,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text("Time: ${a['time']}"),
                  trailing: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: a['status'] == "New"
                          ? Colors.redAccent
                          : Colors.green,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      a['status']!,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ------------------- History Screen -------------------
class HistoryScreen extends StatelessWidget {
  final DataService dataService = DataService();

  String getAlertImage(String type) {
    switch (type) {
      case "Hungry":
        return "assets/img/hungry.png";
      case "Diaper":
        return "assets/img/diaper.png";
      case "Sleep":
        return "assets/img/sleep.png";
      case "Cry":
        return "assets/img/cry.png";
      default:
        return "assets/img/parent.png";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("History")),
      body: Stack(
        children: [
          Container(decoration: BoxDecoration(image: DecorationImage(image: AssetImage('assets/img/historybg.png'), fit: BoxFit.cover))),
          FutureBuilder<List<Map<String, String>>>(
            future: dataService.fetchHistory(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());
              final history = snap.data ?? [];
              if (history.isEmpty) return Center(child: Text("No History Yet!", style: TextStyle(color: Colors.white)));
              return ListView.builder(
                padding: EdgeInsets.all(12),
                itemCount: history.length,
                itemBuilder: (context, index) {
                  final item = history[index];
                  return Card(
                    color: Colors.white.withOpacity(0.10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    margin: EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: Image.asset(getAlertImage(item['type']!), width: 40),
                      title: Text(item['type']!),
                      subtitle: Text("Time: ${item['time']}"),
                    ),
                  );
                },
              );
            },
          )
        ],
      ),
    );
  }
}

// ------------------- Settings Root Screen -------------------
// This screen holds profile, theme toggle and logout, and links to ProfileDetailsScreen
class SettingsRootScreen extends StatefulWidget {
  @override
  _SettingsRootScreenState createState() => _SettingsRootScreenState();
}

class _SettingsRootScreenState extends State<SettingsRootScreen> {
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    final hour = DateTime.now().hour;
    _isDark = hour >= 18 || hour < 6;
  }

  void _setTheme(bool val) async {
    setState(() => _isDark = val);
    // propagate: easiest approach - pop returning a flag (dashboard listens)
    Navigator.pop(context, 'themeChanged'); // return to dashboard to re-evaluate theme if needed
    // in a full app you'd lift Theme state up or use provider
  }

  Future<void> _logoutToHome() async {
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => HomeScreen(onThemeChanged: (b) {})), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Settings"),
      ),
      body: Container(
        decoration: BoxDecoration(image: DecorationImage(image: AssetImage('assets/img/lightbg.png'), fit: BoxFit.cover)),
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            ListTile(
              leading: Icon(Icons.person),
              title: Text("Profile Details"),
              trailing: Icon(Icons.arrow_forward_ios),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileDetailsScreen())),
            ),
            SwitchListTile(
              title: Text("Dark Mode"),
              value: _isDark,
              onChanged: (v) {
                setState(() => _isDark = v);
                _setTheme(v);
              },
            ),
            ListTile(
              leading: Icon(Icons.logout),
              title: Text("Logout"),
              onTap: _logoutToHome,
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------- Profile Details (editable, persisted) -------------------
class ProfileDetailsScreen extends StatefulWidget {
  @override
  _ProfileDetailsScreenState createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _babyNameCtrl = TextEditingController();
  final _babyAgeCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    _nameCtrl.text = prefs.getString('parentName') ?? '';
    _emailCtrl.text = prefs.getString('email') ?? '';
    _babyNameCtrl.text = prefs.getString('babyName') ?? '';
    _babyAgeCtrl.text = prefs.getString('babyAge') ?? '';
    _contactCtrl.text = prefs.getString('contact') ?? '';
    setState(() {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('parentName', _nameCtrl.text.trim());
    await prefs.setString('email', _emailCtrl.text.trim());
    await prefs.setString('babyName', _babyNameCtrl.text.trim());
    await prefs.setString('babyAge', _babyAgeCtrl.text.trim());
    await prefs.setString('contact', _contactCtrl.text.trim());
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profile saved')));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _babyNameCtrl.dispose();
    _babyAgeCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    final contactRegex = RegExp(r'^[0-9]{10}$');

    return Scaffold(
      appBar: AppBar(title: Text("Profile Details")),
      body: Container(
        decoration: BoxDecoration(image: DecorationImage(image: AssetImage('assets/img/log.png'), fit: BoxFit.cover)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                padding: EdgeInsets.all(14),
                color: Colors.white.withOpacity(0.10),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(labelText: "Parent Name"),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter name' : null,
                      ),
                      SizedBox(height: 10),
                      TextFormField(
                        controller: _emailCtrl,
                        decoration: InputDecoration(labelText: "Email"),
                        validator: (v) => v == null || !emailRegex.hasMatch(v) ? 'Enter valid email' : null,
                      ),
                      SizedBox(height: 10),
                      TextFormField(
                        controller: _babyNameCtrl,
                        decoration: InputDecoration(labelText: "Baby Name"),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter baby name' : null,
                      ),
                      SizedBox(height: 10),
                      TextFormField(
                        controller: _babyAgeCtrl,
                        decoration: InputDecoration(labelText: "Baby Age"),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter baby age' : null,
                      ),
                      SizedBox(height: 10),
                      TextFormField(
                        controller: _contactCtrl,
                        decoration: InputDecoration(labelText: "Contact Number"),
                        keyboardType: TextInputType.phone,
                        validator: (v) => v == null || !contactRegex.hasMatch(v) ? 'Enter 10 digit number' : null,
                      ),
                      SizedBox(height: 18),
                      ElevatedButton(onPressed: _save, child: Text("Save")),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
