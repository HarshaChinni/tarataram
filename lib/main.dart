import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/models.dart';
import 'core/store.dart';
import 'core/ui.dart';
import 'features/capture/capture.dart';
import 'features/capture/dictation.dart';
import 'features/cookbook/cookbook.dart';
import 'features/cooking/cooking.dart';
import 'features/family/family.dart';
import 'features/family/sharing.dart';
import 'features/planner/planner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Launch());
}

class _Launch extends StatefulWidget {
  const _Launch();

  @override
  State<_Launch> createState() => _LaunchState();
}

class _LaunchState extends State<_Launch> {
  late Future<CookbookStore> _opening = CookbookStore.open();

  @override
  Widget build(BuildContext context) => FutureBuilder<CookbookStore>(
    future: _opening,
    builder: (context, snapshot) {
      if (snapshot.data case final store?) {
        return TarataramApp(store: store);
      }
      return MaterialApp(
        theme: kitchenTheme(Brightness.light),
        darkTheme: kitchenTheme(Brightness.dark),
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'The cookbook could not open.\nవంటల పుస్తకాన్ని తెరవలేకపోయాం.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () =>
                              setState(() => _opening = CookbookStore.open()),
                          child: const Text('Try again · మళ్లీ ప్రయత్నించండి'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}

class TarataramApp extends StatelessWidget {
  const TarataramApp({super.key, required this.store});
  final CookbookStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => MaterialApp(
      title: 'tarataram',
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      debugShowCheckedModeBanner: false,
      locale: Locale(store.locale),
      supportedLocales: const [Locale('en'), Locale('te')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: kitchenTheme(Brightness.light),
      darkTheme: kitchenTheme(Brightness.dark),
      home: _CookbookShell(store: store),
    ),
  );
}

class _CookbookShell extends StatefulWidget {
  const _CookbookShell({required this.store});
  final CookbookStore store;

  @override
  State<_CookbookShell> createState() => _CookbookShellState();
}

class _CookbookShellState extends State<_CookbookShell> {
  static const _inbox = MethodChannel('tarataram/snapshot_inbox');
  bool _reading = false;
  bool _queued = false;
  int _tab = 0;

  CookbookStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    _inbox.setMethodCallHandler((call) async {
      if (call.method == 'available') await _readInbox();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_readInbox());
    });
  }

  @override
  void dispose() {
    _inbox.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _readInbox() async {
    if (_reading) {
      _queued = true;
      return;
    }
    _reading = true;
    try {
      while (mounted) {
        final bytes = await _inbox.invokeMethod<Uint8List>('next');
        if (bytes == null || !mounted) break;
        await importSnapshot(context, _store, bytes);
      }
    } on MissingPluginException {
      // File-picker import remains available on the web preview.
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                context,
                'Could not open the shared snapshot.',
                'పంపిన ఫైల్‌ను తెరవలేకపోయాం.',
              ),
            ),
          ),
        );
      }
    } finally {
      _reading = false;
      if (_queued && mounted) {
        _queued = false;
        unawaited(_readInbox());
      }
    }
  }

  Future<Recipe?> _edit(Recipe recipe) {
    if (_store.childMode) return Future.value();
    return Navigator.push<Recipe>(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeEditorPage(
          store: _store,
          draft: recipe,
          dictationBuilder: (controller) =>
              DictationButton(controller: controller),
        ),
      ),
    );
  }

  void _capture() {
    if (_store.childMode) return;
    Navigator.push<Recipe>(
      context,
      MaterialPageRoute(builder: (_) => CapturePage(onDraft: _edit)),
    ).then((recipe) {
      if (recipe != null && mounted) _open(recipe);
    });
  }

  void _open(Recipe recipe) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (detail) => RecipeDetailPage(
          store: _store,
          recipeId: recipe.id,
          onEdit: _edit,
          onCook: (value) => Navigator.push<void>(
            detail,
            MaterialPageRoute(
              builder: (_) => CookPage(store: _store, recipeId: value.id),
            ),
          ),
          onShare: (value) => showRecipeShare(detail, _store, value),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: IndexedStack(
          index: _tab,
          children: [
            CookbookPage(
              store: _store,
              onCapture: _capture,
              onOpen: _open,
              onEdit: _edit,
            ),
            SafeArea(bottom: false, child: PlannerPage(store: _store)),
            MorePage(store: _store),
          ],
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _tab = index);
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.menu_book_outlined),
          selectedIcon: const Icon(Icons.menu_book),
          label: tr(context, 'Cookbook', 'వంటల పుస్తకం'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.calendar_today_outlined),
          selectedIcon: const Icon(Icons.calendar_month),
          label: tr(context, 'Planner', 'వంట ప్రణాళిక'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.more_horiz),
          label: tr(context, 'More', 'మరిన్ని'),
        ),
      ],
    ),
  );
}
