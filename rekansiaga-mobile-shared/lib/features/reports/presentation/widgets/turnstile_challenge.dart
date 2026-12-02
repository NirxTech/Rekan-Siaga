import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

typedef TurnstileChallengeBuilder = Widget Function({
  required String action,
  required ValueChanged<String?> onToken,
});

final turnstileChallengeBuilderProvider = Provider<TurnstileChallengeBuilder>(
  (ref) =>
      ({required action, required onToken}) =>
          TurnstileChallenge(action: action, onToken: onToken),
);

class TurnstileChallenge extends StatefulWidget {
  const TurnstileChallenge({
    required this.action,
    required this.onToken,
    super.key,
  });

  final String action;
  final ValueChanged<String?> onToken;

  @override
  State<TurnstileChallenge> createState() => _TurnstileChallengeState();
}

class _TurnstileChallengeState extends State<TurnstileChallenge> {
  WebViewController? _controller;
  late final String _siteKey;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _siteKey = '';
      _failed = true;
      return;
    }
    try {
      _siteKey = dotenv.env['VITE_TURNSTILE_SITE_KEY']?.trim() ?? '';
    } on NotInitializedError {
      _siteKey = '';
    }
    _failed = _siteKey.isEmpty;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'RekanSiagaTurnstile',
        onMessageReceived: _handleMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) {
              _failClosed();
              return NavigationDecision.prevent;
            }
            if (uri.scheme == 'about' &&
                (uri.path == 'blank' || uri.path == 'srcdoc')) {
              return NavigationDecision.navigate;
            }
            final isChallengeHost =
                uri.host == 'challenges.cloudflare.com' ||
                uri.host.endsWith('.challenges.cloudflare.com');
            if (uri.scheme == 'https' &&
                (uri.host == 'localhost' || isChallengeHost)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            // Cloudflare documents optional challenge subresource failures;
            // fail closed only when the widget's top-level document failed.
            if (error.isForMainFrame == true) _failClosed();
          },
        ),
      )
      ..loadHtmlString(
        _html(_siteKey, widget.action),
        baseUrl: 'https://localhost/',
      );
  }

  void _handleMessage(JavaScriptMessage message) {
    final value = message.message;
    if (value == 'expired' || value == 'error' || value.length > 2048) {
      _failClosed();
      return;
    }
    if (value.length < 20 || !RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(value)) {
      _failClosed();
      return;
    }
    widget.onToken(value);
  }

  void _failClosed() {
    if (mounted && !_failed) setState(() => _failed = true);
    widget.onToken(null);
  }

  void _reload() {
    if (_siteKey.isEmpty) return;
    widget.onToken(null);
    setState(() => _failed = false);
    _controller?.loadHtmlString(
      _html(_siteKey, widget.action),
      baseUrl: 'https://localhost/',
    );
  }

  static String _html(String siteKey, String action) {
    final encodedKey = jsonEncode(siteKey);
    final encodedAction = jsonEncode(action);
    return '''<!doctype html>
<html lang="id"><head><meta name="viewport" content="width=device-width, initial-scale=1">
<style>html,body{margin:0;padding:0;background:transparent;font-family:Arial,sans-serif}#widget{min-height:65px}.state{font-size:12px;color:#475569}</style>
<script src="https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit" async defer></script>
</head><body><div id="widget"></div><div id="state" class="state">Memuat verifikasi keamanan…</div>
<script>
function mount(){
  if(!window.turnstile){
    if(Date.now()-startedAt>15000){document.getElementById('state').textContent='Verifikasi tidak merespons. Muat ulang untuk mencoba lagi.';RekanSiagaTurnstile.postMessage('error');return;}
    setTimeout(mount,250);return;
  }
  document.getElementById('state').textContent='';
  window.turnstile.render('#widget',{
    sitekey:$encodedKey,
    action:$encodedAction,
    callback:function(token){RekanSiagaTurnstile.postMessage(token);},
    'expired-callback':function(){RekanSiagaTurnstile.postMessage('expired');},
    'error-callback':function(){document.getElementById('state').textContent='Verifikasi gagal dimuat.';RekanSiagaTurnstile.postMessage('error');}
  });
}
const startedAt=Date.now();
mount();
</script></body></html>''';
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Verifikasi dan pengiriman laporan tidak tersedia pada development preview Web. Gunakan aplikasi Android untuk fitur ini.',
        ),
      );
    }
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _siteKey.isEmpty
                  ? 'Kunci publik verifikasi belum dikonfigurasi.'
                  : 'Verifikasi keamanan tidak tersedia. Periksa koneksi sebelum mencoba lagi.',
            ),
            if (_siteKey.isNotEmpty)
              TextButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang verifikasi'),
              ),
          ],
        ),
      );
    }
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return SizedBox(height: 86, child: WebViewWidget(controller: controller));
  }
}
