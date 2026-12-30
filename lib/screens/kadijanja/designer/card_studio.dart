import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../../providers/auth_provider.dart';
import '../../../core/components/app_notification.dart';
import '../data/mobile_data.dart';
import '../models/event_model.dart';
import 'card_creation_progress.dart';

const _red = Color(0xFFC62828);
final _studio = Uri.parse('https://kadijanja.co.tz/mobile-designer');

/// Entry from the landing page, or directly from the authenticated home.
Future<void> openCardStudio(BuildContext context, {int? eventId}) async {
  if (!context.read<AuthProvider>().isAuthenticated) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => eventId == null
        ? const _EventPicker()
        : CardStudio(eventId: eventId),
  ));
}

class _EventPicker extends StatefulWidget {
  const _EventPicker();
  @override
  State<_EventPicker> createState() => _EventPickerState();
}

class _EventPickerState extends State<_EventPicker> {
  late Future<List<EventModel>> _events;
  String _search = '';
  @override
  void initState() {
    super.initState();
    _load();
  }
  void _load() {
    _events = MobileData.events(context.read<AuthProvider>().token ?? '');
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Card Studio')),
    backgroundColor: const Color(0xFFF6F5F3),
    body: SafeArea(child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Choose an event', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        TextField(
          onChanged: (value) => setState(() => _search = value),
          decoration: InputDecoration(hintText: 'Search events', prefixIcon: const Icon(Icons.search),
            filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
        ),
        const SizedBox(height: 14),
        Expanded(child: FutureBuilder<List<EventModel>>(
          future: _events,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: _red));
            }
            if (snapshot.hasError) {
              return Center(child: OutlinedButton(onPressed: () => setState(_load), child: const Text('Retry loading events')));
            }
            final items = (snapshot.data ?? []).where((e) => e.matches(_search)).toList();
            if (items.isEmpty) {
              return Center(child: Text(_search.isEmpty ? 'Create an event first, then return to Card Studio.' : 'No matching events.', textAlign: TextAlign.center));
            }
            return ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final event = items[i];
                return Card(
                  elevation: 0, margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.event_outlined, color: _red),
                    title: Text(event.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(event.code),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushReplacement(context, MaterialPageRoute<void>(
                      builder: (_) => CardStudio(eventId: event.id),
                    )),
                  ),
                );
              },
            );
          },
        )),
      ]),
    )),
  );
}

class CardStudio extends StatefulWidget {
  final int eventId;
  const CardStudio({super.key, required this.eventId});
  @override
  State<CardStudio> createState() => _CardStudioState();
}

class _CardStudioState extends State<CardStudio> {
  late final WebViewController _web;
  final _cookies = WebViewCookieManager();
  bool _opening = true, _sharing = false, _closing = false;
  bool _ready = false;
  String? _error;
  int _progress = 0;
  int? _formStep;
  int _stepMessageGeneration = 0;
  String _currentPath = '';
  String? _authToken;

  bool _trusted(Uri? uri) => uri != null && uri.scheme == 'https' &&
      uri.host == _studio.host && uri.port == 443 && uri.userInfo.isEmpty;
  bool _allowed(Uri? uri) => _trusted(uri) && (
      uri!.path == '/mobile-designer' || uri.path == '/mobile-designer/session' ||
      uri.path == '/templates' || uri.path.startsWith('/templates/'));

  bool _isCreatePath(String path) =>
      path == '/templates/custom-design' || path.startsWith('/templates/custom-design/');

  @override
  void initState() {
    super.initState();
    _web = WebViewController();
    _start();
  }

  Future<void> _start() async {
    if (!mounted || _closing) return;
    setState(() { _opening = true; _error = null; _progress = 0; _ready = false; _formStep = null; _stepMessageGeneration++; });
    final auth = context.read<AuthProvider>();
    final token = auth.token ?? '';
    _authToken = token;
    try {
      await _cookies.clearCookies();
      await _web.clearCache();
      await _web.clearLocalStorage();
      await _web.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _web.setBackgroundColor(const Color(0xFFF6F5F3));
      await _web.enableZoom(false);
      try { await _web.removeJavaScriptChannel('KJStudioExport'); } catch (_) {}
      await _web.addJavaScriptChannel('KJStudioExport', onMessageReceived: _export);
      try { await _web.removeJavaScriptChannel('KJStudioStep'); } catch (_) {}
      await _web.addJavaScriptChannel('KJStudioStep', onMessageReceived: _onFormStep);
      await _web.setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          final uri = Uri.tryParse(request.url);
          if (_allowed(uri)) return NavigationDecision.navigate;
          if (request.isMainFrame && _trusted(uri) && uri!.path == '/') {
            if (mounted) setState(() { _error = 'Your designer session expired. Reconnect to continue.'; _opening = false; });
          }
          return NavigationDecision.prevent;
        },
        onPageStarted: (url) {
          if (!mounted || _closing) return;
          _currentPath = Uri.tryParse(url)?.path ?? '';
          setState(() { _progress = 0; _formStep = null; _stepMessageGeneration++; });
        },
        onProgress: (progress) {
          if (mounted && !_closing) setState(() => _progress = progress);
        },
        onPageFinished: (url) async {
          if (!mounted || _closing) return;
          final uri = Uri.tryParse(url);
          setState(() {
            _opening = false; _progress = 100;
            if (uri?.path == '/mobile-designer/session') {
              _error = 'Unable to establish the designer session. Please reconnect.';
            }
          });
          if (_trusted(uri) && _isCreatePath(uri!.path) && uri.path == _currentPath) {
            try {
              await _web.runJavaScript(_stepBridge);
            } catch (_) {
              // The existing Laravel stepper remains usable if injection fails.
            }
          }
        },
        onWebResourceError: (error) {
          if (mounted && error.isForMainFrame == true && !_closing) {
            setState(() { _error = 'Unable to open Card Studio. Check your connection and retry.'; _opening = false; });
          }
        },
      ));
      // Android WebView needs a real native picker for HTML file inputs.
      final platform = _web.platform;
      if (platform is AndroidWebViewController) {
        await platform.setOnShowFileSelector((params) async {
          if (_closing || !mounted || params.mode == FileSelectorMode.save) return [];
          try {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.image,
              allowMultiple: params.mode == FileSelectorMode.openMultiple,
              withData: false,
            );
            return result?.files.where((f) => f.path != null)
                .map((f) => Uri.file(f.path!).toString()).toList() ?? [];
          } catch (_) { return []; }
        });
      }
      final response = await MobileData.request(token, 'designer/session',
        method: 'POST', body: {'event_id': widget.eventId});
      final ticket = response['ticket']?.toString() ?? '';
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(ticket)) throw StateError('Invalid designer session.');
      if (!mounted || _closing || auth.token != token) return;
      // Single-use handoff in a header, never a URL or JavaScript variable.
      await _web.loadRequest(_studio.replace(path: '/mobile-designer/session'),
        headers: {'Authorization': 'Bearer $ticket'});
      if (mounted && !_closing) setState(() => _ready = true);
    } catch (_) {
      if (mounted && !_closing) {
        setState(() {
        _error = 'Unable to connect to Card Studio. Please retry.';
        _opening = false;
      });
      }
    }
  }

  // No form values, credentials or personal data cross this channel.
  static const _stepBridge = r'''// Installed only on the trusted custom-design page after it finishes loading.
// Observe the existing step panels instead of duplicating validation or saving.
(function () {
  if (!/^\/templates\/custom-design(?:\/|$)/.test(location.pathname)) return;
  if (window.__kjNativeProgressObserver) return;
  const form = document.getElementById('templateForm');
  if (!form || !window.KJStudioStep) return;
  const design = form.querySelector('[data-kj-step="1"]');
  const settings = form.querySelector('[data-kj-step="2"]');
  if (!design || !settings) return;
  let last = null;
  window.__kjHideWebProgress = function () {
    const oldDesign = document.getElementById('kjStepDesign');
    const oldSettings = document.getElementById('kjStepSettings');
    const legacyRow = oldDesign && oldSettings &&
      oldDesign.parentElement === oldSettings.parentElement
      ? oldDesign.parentElement : null;
    const header = document.getElementById('kjProgressStepper') || legacyRow;
    if (header && form.contains(header)) header.style.setProperty('display', 'none', 'important');
  };
  function report() {
    if (design.hidden === settings.hidden) return;
    const step = design.hidden ? 2 : 1;
    if (step === last) return;
    const changed = last !== null;
    last = step;
    window.KJStudioStep.postMessage(String(step));
    if (changed) {
      requestAnimationFrame(function () {
        const panel = step === 1 ? design : settings;
        if (!panel.hidden) panel.scrollIntoView({
          block: 'start',
          behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth'
        });
      });
    }
  }
  const observer = new MutationObserver(report);
  observer.observe(design, { attributes: true, attributeFilter: ['hidden'] });
  observer.observe(settings, { attributes: true, attributeFilter: ['hidden'] });
  window.__kjNativeProgressObserver = observer;
  report();
})();''';

  Future<void> _onFormStep(JavaScriptMessage message) async {
    if (!mounted || _closing || _error != null || !_isCreatePath(_currentPath)) return;
    if (message.message != '1' && message.message != '2') return;
    final generation = ++_stepMessageGeneration;
    try {
      final uri = Uri.tryParse(await _web.currentUrl() ?? '');
      if (!mounted || _closing || _error != null || generation != _stepMessageGeneration ||
          context.read<AuthProvider>().token != _authToken ||
          !_trusted(uri) || !_isCreatePath(uri!.path) || uri.path != _currentPath) {
        return;
      }
      final step = int.parse(message.message);
      if (_formStep != step) setState(() => _formStep = step);
      // Hide the web header only after native state was accepted. The form's
      // buttons, validation, panels and saving remain exactly as before.
      await _web.runJavaScript("if (window.__kjHideWebProgress) window.__kjHideWebProgress();");
    } catch (_) {
      // Non-critical UI bridge; never block card creation.
    }
  }

  Future<void> _export(JavaScriptMessage message) async {
    if (!mounted || _sharing || _closing || !_currentPath.startsWith('/templates/editor/')) return;
    final url = Uri.tryParse(await _web.currentUrl() ?? '');
    if (!mounted || _closing || _sharing || context.read<AuthProvider>().token != _authToken ||
        !_trusted(url) || !url!.path.startsWith('/templates/editor/')) {
      return;
    }
    if (message.message.length > 32 * 1024 * 1024 || !message.message.startsWith('data:image/png;base64,')) {
      AppNotification.show(context, message: 'Image is too large to share.', type: AppNotificationType.warning);
      return;
    }
    _sharing = true;
    try {
      final bytes = base64Decode(message.message.substring('data:image/png;base64,'.length));
      if (bytes.length < 8 || bytes[0] != 137 || bytes[1] != 80 || bytes[2] != 78 || bytes[3] != 71 ||
          bytes[4] != 13 || bytes[5] != 10 || bytes[6] != 26 || bytes[7] != 10) {
        throw const FormatException('Invalid PNG');
      }
      if (!mounted) return;
      final name = 'kadijanja_card_${DateTime.now().millisecondsSinceEpoch}.png';
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png', name: name)],
        fileNameOverrides: [name],
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ));
    } catch (_) {
      if (mounted) AppNotification.show(context, message: 'Unable to share this image.', type: AppNotificationType.error);
    } finally { _sharing = false; }
  }

  Future<bool> _confirmLeave() async {
    if (!_currentPath.startsWith('/templates/') || _error != null) return true;
    return await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Leave this design?'),
      content: const Text('Save your changes first. Unsaved changes may be lost.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep editing')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
      ],
    )) ?? false;
  }

  Future<bool> _exit() async {
    if (_closing || !await _confirmLeave()) return false;
    _closing = true;
    try {
      if (_ready && _allowed(Uri.tryParse(await _web.currentUrl() ?? ''))) {
        // Same-origin logout uses the current Laravel CSRF token.
        await _web.runJavaScript("""
          (function(){const meta=document.querySelector('meta[name="csrf-token"]');
          if(meta){const form=new FormData();form.append('_token',meta.content);
          navigator.sendBeacon('/mobile-designer/close',form);}})();
        """);
      }
    } catch (_) {}
    try { await _cookies.clearCookies(); await _web.clearLocalStorage(); await _web.clearCache(); } catch (_) {}
    return true;
  }

  Future<void> _home() async {
    if (_ready && await _confirmLeave()) {
      await _web.loadRequest(_studio);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Never keep a former account's web session visible after mobile sign-out.
    final token = context.watch<AuthProvider>().token;
    if (_authToken != null && token != _authToken && !_closing) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || _closing) return;
        _closing = true;
        try { await _cookies.clearCookies(); await _web.clearLocalStorage(); } catch (_) {}
        if (mounted) Navigator.pop(context);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return WillPopScope(
      onWillPop: _exit,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F5F3),
        appBar: AppBar(
          title: const Text('Card Studio', style: TextStyle(fontWeight: FontWeight.w700)),
          actions: [
            IconButton(tooltip: 'My designs', icon: const Icon(Icons.grid_view_rounded), onPressed: _ready && _error == null ? _home : null),
            IconButton(tooltip: 'Reconnect', icon: const Icon(Icons.refresh), onPressed: _opening ? null : () async {
              if (await _confirmLeave()) {
                await _start();
              }
            }),
          ],
          bottom: _progress < 100 && _error == null ? PreferredSize(preferredSize: const Size.fromHeight(2),
            child: LinearProgressIndicator(value: _progress == 0 ? null : _progress / 100, color: _red)) : null,
        ),
        body: SafeArea(
          child: _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: () async {
                await _start();
              }, child: const Text('Try again')),
            ])))
          : _ready ? Column(
              children: [
                if (_formStep != null)
                  CardCreationProgress(step: _formStep!),
                Expanded(
                  key: const ValueKey('card-studio-web-slot'),
                  child: WebViewWidget(controller: _web),
                ),
              ],
            )
          : const Center(child: CircularProgressIndicator(color: _red)),
        ),
      ),
    );
  }
}
