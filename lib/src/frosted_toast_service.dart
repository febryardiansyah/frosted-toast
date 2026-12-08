part of 'frosted_toast_component.dart';

class FrostedToastOverlay extends StatelessWidget {
  final Widget child;

  const FrostedToastOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Overlay(
        key: FrostedToastService.overlayKey,
        initialEntries: [
          OverlayEntry(builder: (context) => Scaffold(body: child)),
        ],
      ),
    );
  }
}

class FrostedToastService {
  static final GlobalKey<OverlayState> _overlayKey = GlobalKey<OverlayState>();
  static OverlayEntry? _overlayEntry;
  static _FrostedToastComponentState? _toastState;

  static bool get isInitialized => _overlayKey.currentState?.mounted == true;

  static void showToast(
    BuildContext context, {
    FrostedToastOptions options = const FrostedToastOptions(),
  }) {
    _checkInitialize();
    dismissToast();

    // Capture the entry locally so that each toast only ever removes itself,
    // even if a newer toast has replaced the static fields in the meantime.
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => FrostedToastComponent(
        options: FrostedToastOptions(
          message: options.message,
          alignment: options.alignment,
          isDarkBackground: options.isDarkBackground,
          child: options.child,
          insetsPadding: options.insetsPadding,
          duration: options.duration,
          autoDismiss: options.autoDismiss,
          onInit: (state) {
            if (identical(_overlayEntry, entry)) _toastState = state;
          },
        ),
        onDismiss: () => _removeEntry(entry),
      ),
    );

    _overlayEntry = entry;
    _overlayKey.currentState?.insert(entry);
  }

  static void dismissToast() {
    _checkInitialize();
    final entry = _overlayEntry;
    final state = _toastState;
    // Detach the current toast first so that a toast shown right after this
    // call is never affected by the dismissal of this one.
    _overlayEntry = null;
    _toastState = null;

    if (state != null && state.mounted) {
      // Animates out, then removes its own entry via onDismiss.
      state.dismiss();
    } else {
      // Inserted but not built yet (e.g. showToast called twice within the
      // same frame): remove it immediately. A non-null _overlayEntry is always
      // still inserted, because every removal path also clears it.
      entry?.remove();
    }
  }

  static void _removeEntry(OverlayEntry entry) {
    if (entry.mounted) entry.remove();
    if (identical(_overlayEntry, entry)) {
      _overlayEntry = null;
      _toastState = null;
    }
  }

  static void _checkInitialize() {
    if (!isInitialized) {
      throw Exception(
          '''FrostedToastOverlay is not initialized. Please wrap your app with FrostedToastOverlay.
            Example:   
              return MaterialApp(
                title: 'Flutter Demo',
                home: const MyHomePage(title: 'Flutter Demo Home Page'),
                debugShowCheckedModeBanner: false,
                builder: (context, child) {
                  return FrostedToastOverlay(
                    child: child ?? const MyHomePage(title: 'Flutter Demo Home Page'),
                  );
                },
              );
          ''');
    }
  }

  static GlobalKey<OverlayState> get overlayKey => _overlayKey;
}
