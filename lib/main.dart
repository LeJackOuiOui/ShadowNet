import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';
import 'package:vibration/vibration.dart';
import 'package:geolocator/geolocator.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'dart:async';

void main() {
  runApp(const ShadowNetApp());
}

class ShadowNetApp extends StatelessWidget {
  const ShadowNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShadowNet Protocol',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        textTheme: GoogleFonts.robotoMonoTextTheme(ThemeData.dark().textTheme)
            .apply(
              bodyColor: const Color(0xFF00FF41),
              displayColor: const Color(0xFF00FF41),
            ),
      ),
      home: const TerminalScreen(),
    );
  }
}

class TerminalScreen extends StatefulWidget {
  const TerminalScreen({super.key});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  final LocalAuthentication auth = LocalAuthentication();

  bool _isAuthenticated = false;
  bool _isLocked = false; // true = pantalla roja activa
  bool _isProcessing = false; // true = diálogo biométrico abierto
  int _failedAttempts = 0; // conteo real de veces que el usuario falló
  int _lockSecondsRemaining = 5;
  int _systemLockSeconds = 0; // 0 = no hay bloqueo del sistema activo

  Position? _currentPosition;

  final List<Map<String, dynamic>> _nodos = [
    {
      'nombre': 'SENA Mosquera',
      'mision': 'Hackear el servidor de notas',
      'lat': 4.6953,
      'lng': -74.2166,
    },
    {
      'nombre': 'Parque Principal',
      'mision': 'Interceptar señal de radio',
      'lat': 4.7059,
      'lng': -74.2302,
    },
    {
      'nombre': 'Zona Industrial',
      'mision': 'Sabotaje de drones',
      'lat': 4.7200,
      'lng': -74.2000,
    },
  ];

  @override
  void initState() {
    super.initState();
    _authenticate();
  }

  // ── AUTENTICACIÓN ────────────────────────────────────────────────────────
  Future<void> _authenticate() async {
    if (_isProcessing || _isLocked) return;
    setState(() => _isProcessing = true);

    bool success = false;

    final cancelTimer = Timer(const Duration(seconds: 8), () {
      auth.stopAuthentication();
    });

    try {
      success = await auth.authenticate(
        localizedReason: 'VALIDACIÓN DE ADN REQUERIDA — PROTOCOLO SHADOWNET',
        options: const AuthenticationOptions(
          stickyAuth: false,
          biometricOnly: true,
        ),
      );
    } on PlatformException catch (e) {
      success = false;

      // Android bloqueó biométricamente — no contar como fallo tuyo
      // ni permitir más intentos hasta que el sistema se desbloquee
      if (e.code == auth_error.lockedOut ||
          e.code == auth_error.permanentlyLockedOut) {
        cancelTimer.cancel();
        if (mounted) setState(() => _isProcessing = false);
        // Mostrar mensaje y salir — no tocar _failedAttempts
        _showSystemLockedMessage(e.code == auth_error.permanentlyLockedOut);
        return; // ← corta aquí, no llega al bloque else de abajo
      }
    } finally {
      cancelTimer.cancel();
      if (mounted) setState(() => _isProcessing = false);
    }

    if (!mounted) return;

    if (success) {
      setState(() {
        _isAuthenticated = true;
        _failedAttempts = 0;
      });
      _iniciarGeoRadar();
    } else {
      setState(() => _failedAttempts++);
      if (_failedAttempts >= 3) {
        await _triggerSelfDestruct();
      }
    }
  }

  // Mensaje cuando Android bloqueó — no es fallo de tu app
  Future<void> _showSystemLockedMessage(bool isPermanent) async {
    if (!mounted) return;

    if (isPermanent) {
      // Bloqueo permanente — no hay countdown, solo mensaje fijo
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.deepOrange,
          duration: Duration(seconds: 6),
          content: Text(
            "> SISTEMA ANDROID BLOQUEADO\n> DESBLOQUEA EL TELÉFONO PRIMERO",
            style: TextStyle(fontFamily: 'RobotoMono', fontSize: 12),
          ),
        ),
      );
      return;
    }

    // Bloqueo temporal — countdown visible en pantalla
    setState(() => _systemLockSeconds = 30);

    for (int i = 30; i > 0; i--) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) setState(() => _systemLockSeconds = i - 1);
    }

    // Al llegar a 0, limpia el estado
    if (mounted) setState(() => _systemLockSeconds = 0);
  }

  // ── AUTODESTRUCCIÓN ──────────────────────────────────────────────────────

  // ── GEOLOCALIZACIÓN ──────────────────────────────────────────────────────

  // ── BUILD ────────────────────────────────────────────────────────────────

  // ── PANTALLA PRINCIPAL ───────────────────────────────────────────────────

  // ── PANTALLA DE BLOQUEO ──────────────────────────────────────────────────

  // ── PANTALLA DE AUTODESTRUCCIÓN ───────────────────────────────────────────
}
