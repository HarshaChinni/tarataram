import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';

import 'sharing.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.store});

  final CookbookStore store;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Text(
            tr(context, 'More', 'మరిన్ని'),
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.people_alt_outlined),
                  title: Text(tr(context, 'Family', 'కుటుంబం')),
                  subtitle: Text(
                    store.activeCook?.name ??
                        tr(
                          context,
                          'Choose an active cook',
                          'వంట చేసేవారిని ఎంచుకోండి',
                        ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, FamilyPage(store: store)),
                ),
                ListTile(
                  leading: const Icon(Icons.ios_share),
                  title: Text(tr(context, 'Sharing', 'పంచుకోండి')),
                  subtitle: Text(
                    tr(
                      context,
                      'Send recipes or a cookbook snapshot',
                      'వంటకాలను లేదా పుస్తకాన్ని పంపండి',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, ShareRecipesPage(store: store)),
                ),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(tr(context, 'Keepsakes', 'జ్ఞాపికలు')),
                  subtitle: Text(
                    tr(
                      context,
                      'Printable English and Telugu recipes',
                      'ముద్రించగల తెలుగు, ఆంగ్ల వంటకాలు',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(
                    context,
                    ShareRecipesPage(store: store, keepsakes: true),
                  ),
                ),
                ListTile(
                  enabled: !store.childMode,
                  leading: const Icon(Icons.file_open_outlined),
                  title: Text(
                    tr(context, 'Import a snapshot', 'తరతరం ఫైల్ చేర్చండి'),
                  ),
                  onTap: store.childMode
                      ? null
                      : () => pickSnapshot(context, store),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(tr(context, 'Language', 'భాష')),
                  trailing: DropdownButton<String>(
                    value: store.locale,
                    onChanged: (code) {
                      if (code != null) {
                        _apply(context, () => store.setLocale(code));
                      }
                    },
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'te', child: Text('తెలుగు')),
                    ],
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.lock_outline),
                  title: Text(
                    tr(
                      context,
                      'Child read-only mode',
                      'పిల్లల కోసం చదవడానికి మాత్రమే',
                    ),
                  ),
                  subtitle: Text(
                    tr(
                      context,
                      'Browse recipes and cook with the family.',
                      'వంటకాలను చూసి కుటుంబంతో వండవచ్చు.',
                    ),
                  ),
                  value: store.childMode,
                  onChanged: (enable) async {
                    if (!enable) {
                      final agreed = await showDialog<bool>(
                        context: context,
                        builder: (dialog) => AlertDialog(
                          title: Text(
                            tr(
                              dialog,
                              'Return to edit mode?',
                              'మార్పుల మోడ్‌కు తిరిగి వెళ్లాలా?',
                            ),
                          ),
                          content: Text(
                            tr(
                              dialog,
                              'An adult can edit recipes and memories again.',
                              'పెద్దవారు వంటకాలను, జ్ఞాపకాలను మళ్లీ మార్చవచ్చు.',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialog, false),
                              child: Text(tr(dialog, 'Cancel', 'రద్దు')),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(dialog, true),
                              child: Text(
                                tr(
                                  dialog,
                                  'Return to edit mode',
                                  'మార్పుల మోడ్‌కు వెళ్లండి',
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (agreed != true || !context.mounted) return;
                    }
                    await _apply(context, () => store.setChildMode(enable));
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _apply(
  BuildContext context,
  Future<void> Function() operation,
) async {
  try {
    await operation();
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(
            context,
            'Could not save this change. Check the details and try again.',
            'మార్పును దాచలేకపోయాం. వివరాలు చూసి మళ్లీ ప్రయత్నించండి.',
          ),
        ),
      ),
    );
  }
}

class FamilyPage extends StatelessWidget {
  const FamilyPage({super.key, required this.store});

  final CookbookStore store;

  Future<void> _member(BuildContext context, [FamilyMember? member]) async {
    var entered = member?.name ?? '';
    final value = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
          member == null
              ? tr(dialog, 'Add family member', 'కుటుంబ సభ్యుడిని చేర్చండి')
              : tr(dialog, 'Edit name', 'పేరు మార్చండి'),
        ),
        content: TextFormField(
          initialValue: entered,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: tr(dialog, 'Name', 'పేరు')),
          onChanged: (text) => entered = text,
          onFieldSubmitted: (text) {
            if (text.trim().isNotEmpty) Navigator.pop(dialog, text);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(tr(dialog, 'Cancel', 'రద్దు')),
          ),
          FilledButton(
            onPressed: () {
              if (entered.trim().isNotEmpty) Navigator.pop(dialog, entered);
            },
            child: Text(tr(dialog, 'Save', 'దాచండి')),
          ),
        ],
      ),
    );
    if (value != null && context.mounted) {
      await _apply(
        context,
        () => store.saveFamilyMember(value, id: member?.id),
      );
    }
  }

  Future<void> _remove(BuildContext context, FamilyMember member) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
          tr(dialog, 'Remove ${member.name}?', '${member.name}ను తీసివేయాలా?'),
        ),
        content: Text(
          tr(
            dialog,
            'Past cooks keep their original attribution.',
            'గత వంటలలో పేర్లు అలాగే ఉంటాయి.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(tr(dialog, 'Cancel', 'రద్దు')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(tr(dialog, 'Remove', 'తీసివేయండి')),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      await _apply(context, () => store.removeFamilyMember(member.id));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Family', 'కుటుంబం'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          Text(
            tr(context, 'Active cook', 'వంట చేసేవారు'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              context,
              'Edits and cooks are attributed to the selected person.',
              'ఎంచుకున్న వ్యక్తి పేరు మార్పులకు, వంటలకు జత అవుతుంది.',
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(tr(context, 'No name', 'పేరు లేదు')),
                selected: store.activeCook == null,
                onSelected: store.childMode
                    ? null
                    : (_) => _apply(context, () => store.selectCook(null)),
              ),
              for (final member in store.family)
                ChoiceChip(
                  label: Text(member.name),
                  selected: store.activeCook?.id == member.id,
                  onSelected: store.childMode
                      ? null
                      : (_) =>
                            _apply(context, () => store.selectCook(member.id)),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            tr(context, 'Family members', 'కుటుంబ సభ్యులు'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final member in store.family)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(member.name),
              trailing: store.childMode
                  ? null
                  : PopupMenuButton<String>(
                      tooltip: tr(
                        context,
                        'Family member options',
                        'కుటుంబ సభ్యుల ఎంపికలు',
                      ),
                      onSelected: (choice) => choice == 'edit'
                          ? _member(context, member)
                          : _remove(context, member),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(
                            tr(context, 'Edit name', 'పేరు మార్చండి'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text(tr(context, 'Remove', 'తీసివేయండి')),
                        ),
                      ],
                    ),
            ),
          if (!store.childMode)
            OutlinedButton.icon(
              onPressed: () => _member(context),
              icon: const Icon(Icons.person_add_outlined),
              label: Text(
                tr(context, 'Add family member', 'కుటుంబ సభ్యుడిని చేర్చండి'),
              ),
            ),
        ],
      ),
    ),
  );
}
