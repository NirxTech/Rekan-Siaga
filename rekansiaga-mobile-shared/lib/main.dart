import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/environment_values.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/accessibility/accessibility_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0xFFF7F9FA),
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFFF7F9FA),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(ProviderScope(child: MyApp(initialization: _initializeBackend())));
}

Future<void> _initializeBackend() async {
  await dotenv.load(fileName: '.env');

  final supabaseUrl = readFirstEnvironmentValue(dotenv.env, const [
    'SUPABASE_URL',
    'VITE_SUPABASE_URL',
  ]);
  final supabaseClientKey = readFirstEnvironmentValue(dotenv.env, const [
    'SUPABASE_PUBLISHABLE_KEY',
    'VITE_SUPABASE_PUBLISHABLE_KEY',
  ]);

  if (supabaseUrl == null || supabaseUrl.isEmpty) {
    throw StateError('Missing SUPABASE_URL or VITE_SUPABASE_URL in .env');
  }
  if (supabaseClientKey == null || supabaseClientKey.isEmpty) {
    throw StateError(
      'Missing SUPABASE_PUBLISHABLE_KEY or '
      'VITE_SUPABASE_PUBLISHABLE_KEY in .env',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseClientKey,
  ).timeout(const Duration(seconds: 15));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.router,
    this.initialization,
    this.welcomeFrameReady,
    this.welcomeLogoReady,
  });

  static final _router = createAppRouter();

  final GoRouter? router;
  final Future<void>? initialization;
  final Future<void>? welcomeFrameReady;
  final Future<void>? welcomeLogoReady;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: fontSizeFactorNotifier,
      builder: (context, fontSizeFactor, _) {
        return MaterialApp.router(
          title: 'RekanSiaga',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.light,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            final appContent = initialization == null
                ? child!
                : FutureBuilder<void>(
                    future: initialization,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const _StartupError();
                      }
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const _StartupLoading();
                      }
                      return child!;
                    },
                  );
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: AppTextScaler(
                  mediaQuery.textScaler,
                  fontSizeFactor,
                ),
              ),
              child: TickerMode(
                enabled: true,
                child: _StartupWelcome(
                  firstFrameReady:
                      welcomeFrameReady ??
                      WidgetsBinding.instance.waitUntilFirstFrameRasterized,
                  canonicalLogoReady: welcomeLogoReady,
                  child: appContent,
                ),
              ),
            );
          },
          routerConfig: router ?? _router,
        );
      },
    );
  }
}

class _StartupLoading extends StatelessWidget {
  const _StartupLoading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _StartupError extends StatelessWidget {
  const _StartupError();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              'RekanSiaga belum dapat memulai layanan.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Periksa konfigurasi dan koneksi layanan pengembangan, lalu buka aplikasi kembali.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    ),
  );
}

class _StartupWelcome extends StatefulWidget {
  const _StartupWelcome({
    required this.child,
    required this.firstFrameReady,
    required this.canonicalLogoReady,
  });
  final Widget child;
  final Future<void> firstFrameReady;
  final Future<void>? canonicalLogoReady;

  @override
  State<_StartupWelcome> createState() => _StartupWelcomeState();
}

class _StartupWelcomeState extends State<_StartupWelcome>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5500),
  );
  bool _visible = true;
  bool _mounted = true;
  bool _started = false;

  void _dismissWelcome() {
    if (!mounted || !_visible) return;
    setState(() => _visible = false);
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _mounted = false);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final canonicalLogoReady =
        widget.canonicalLogoReady ??
        precacheImage(
          const AssetImage('assets/images/Logo.png'),
          context,
        ).catchError((Object _) {});

    Future.wait<void>([widget.firstFrameReady, canonicalLogoReady]).then((_) {
      if (!mounted) return;
      _startWelcome(reduceMotion);
    });
  }

  void _startWelcome(bool reduceMotion) {
    if (reduceMotion) {
      _controller.value = 1;
      Future<void>.delayed(const Duration(milliseconds: 850), () {
        _dismissWelcome();
      });
    } else {
      _controller.forward().whenComplete(_dismissWelcome);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (_mounted)
        IgnorePointer(
          ignoring: !_visible,
          child: AnimatedOpacity(
            key: const ValueKey('startup-welcome-overlay'),
            duration: const Duration(milliseconds: 350),
            opacity: _visible ? 1 : 0,
            child: _WelcomeAnimation(controller: _controller),
          ),
        ),
    ],
  );
}

class _WelcomeAnimation extends StatelessWidget {
  const _WelcomeAnimation({required this.controller});
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final fadeIn = CurvedAnimation(
      parent: controller,
      curve: const Interval(0, .07, curve: Curves.easeOutCubic),
    );
    final logoScale = Tween<double>(begin: .78, end: 1).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(.06, .56, curve: Curves.easeOutCubic),
      ),
    );
    final titleFade = CurvedAnimation(
      parent: controller,
      curve: const Interval(.57, .66, curve: Curves.easeOutCubic),
    );
    final taglineFade = CurvedAnimation(
      parent: controller,
      curve: const Interval(.67, .73, curve: Curves.easeOutCubic),
    );

    return ColoredBox(
      key: const ValueKey('welcome-background'),
      color: const Color(0xFF0B4C56),
      child: AnimatedBuilder(
        key: const ValueKey('welcome-progress-clock'),
        animation: controller,
        builder: (context, _) => Opacity(
          key: const ValueKey('welcome-content'),
          opacity: fadeIn.value,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  key: const ValueKey('welcome-logo-scale'),
                  scale: logoScale,
                  child: SizedBox(
                    width: 188,
                    height: 188,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 176,
                          height: 176,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0x66FFFFFF),
                              width: 1.2,
                            ),
                          ),
                        ),
                        _LogoAssembly(controller: controller),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                FadeTransition(
                  key: const ValueKey('welcome-title'),
                  opacity: titleFade,
                  child: SlideTransition(
                    position:
                        Tween<Offset>(
                          begin: const Offset(0, .16),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: controller,
                            curve: const Interval(
                              .55,
                              .8,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                        ),
                    child: const Text(
                      'Rekan Siaga',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FadeTransition(
                  key: const ValueKey('welcome-tagline'),
                  opacity: taglineFade,
                  child: const Text(
                    'Rekan Kesiapsiagaan Anda',
                    style: TextStyle(
                      color: Color(0xFFD8ECEE),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The canonical logo is a flattened PNG. These source-image bands move in
/// coordinated directions, then give way to the untouched canonical image.
/// They are not claimed to be independently extracted brand elements.
class _LogoAssembly extends StatelessWidget {
  const _LogoAssembly({required this.controller});

  final AnimationController controller;
  static const side = 152.0;

  @override
  Widget build(BuildContext context) {
    final canonicalOpacity = CurvedAnimation(
      parent: controller,
      curve: const Interval(.49, .56, curve: Curves.easeOut),
    );

    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: controller,
            builder: (context, child) => Opacity(
              key: const ValueKey('welcome-canonical-logo-opacity'),
              opacity: canonicalOpacity.value,
              child: child,
            ),
            child: Image.asset(
              'assets/images/Logo.png',
              key: const ValueKey('welcome-canonical-logo'),
              fit: BoxFit.contain,
            ),
          ),
          _LogoBand(
            controller: controller,
            band: const Rect.fromLTRB(0, 0, 1, .36),
            start: .07,
            end: .50,
            offset: const Offset(-18, -62),
            turns: -.11,
            key: const ValueKey('welcome-logo-band-top'),
          ),
          _LogoBand(
            controller: controller,
            band: const Rect.fromLTRB(0, .34, 1, .68),
            start: .12,
            end: .53,
            offset: const Offset(72, 0),
            turns: .12,
            key: const ValueKey('welcome-logo-band-middle'),
          ),
          _LogoBand(
            controller: controller,
            band: const Rect.fromLTRB(0, .66, 1, 1),
            start: .16,
            end: .56,
            offset: const Offset(-18, 62),
            turns: -.09,
            key: const ValueKey('welcome-logo-band-bottom'),
          ),
        ],
      ),
    );
  }
}

class _LogoBand extends StatelessWidget {
  const _LogoBand({
    super.key,
    required this.controller,
    required this.band,
    required this.start,
    required this.end,
    required this.offset,
    required this.turns,
  });

  final AnimationController controller;
  final Rect band;
  final double start;
  final double end;
  final Offset offset;
  final double turns;

  @override
  Widget build(BuildContext context) {
    final movement = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeInOutCubic),
    );
    final fadeOut = CurvedAnimation(
      parent: controller,
      curve: const Interval(.50, .56, curve: Curves.easeOut),
    );

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final progress = movement.value;
        return Opacity(
          opacity: 1 - fadeOut.value,
          child: Transform.translate(
            offset: Offset.lerp(offset, Offset.zero, progress)!,
            child: Transform.rotate(
              angle: turns * 2 * 3.141592653589793 * (1 - progress),
              child: ClipRect(clipper: _LogoBandClipper(band), child: child),
            ),
          ),
        );
      },
      child: Image.asset(
        'assets/images/Logo.png',
        width: _LogoAssembly.side,
        height: _LogoAssembly.side,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _LogoBandClipper extends CustomClipper<Rect> {
  const _LogoBandClipper(this.band);

  final Rect band;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    size.width * band.left,
    size.height * band.top,
    size.width * band.right,
    size.height * band.bottom,
  );

  @override
  bool shouldReclip(covariant _LogoBandClipper oldClipper) =>
      oldClipper.band != band;
}
