import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ol1n_telemetry/ol1n_telemetry.dart';
import 'package:rymo_core/rymo_core.dart';

import '../l10n/app_localizations.dart';
import '../purchase/language_access.dart';
import '../screens/editor_screen.dart';
import '../state/providers.dart';
import 'warmup.dart';
import 'warmup_state.dart';

/// Today's warm-up on top of the notebooks list.
class WarmupCard extends ConsumerWidget {
  const WarmupCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(warmupWordsProvider).value;
    final done = ref.watch(warmupDaysProvider).value;
    if (all == null || done == null || all.length < kWarmupWords) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final today = DateTime.now();
    final words = warmupFor(today, all);
    final finished = done.contains(dayKey(today));
    final streak = warmupStreak(done, today);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.warmupTitle, style: t.titleMedium),
            const SizedBox(height: 4),
            Text(words.map((w) => w.word).join(' · '), style: t.headlineSmall),
            const SizedBox(height: 4),
            Text(finished ? l.warmupDone : l.warmupTask, style: t.bodyMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                if (streak > 0)
                  Expanded(
                    child: Text(l.warmupStreak(streak), style: t.labelLarge),
                  )
                else
                  const Spacer(),
                FilledButton.tonal(
                  onPressed: () => _start(context, ref, today, words),
                  child: Text(finished ? l.warmupOpen : l.warmupStart),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    DateTime day,
    List<WarmupWord> words,
  ) async {
    final l = AppLocalizations.of(context);
    final date = MaterialLocalizations.of(context).formatShortDate(day);
    await ref.read(notebooksProvider.future);
    final lang = await ref.read(activeLangProvider.future);
    final at = await openWarmupPoem(
      ref.read(notebooksProvider.notifier),
      day: day,
      lang: lang,
      notebookTitle: l.warmupNotebook,
      poemTitle: '$date: ${words.map((w) => w.word).join(', ')}',
    );
    // A new notebook reloads the list; the editor needs it loaded.
    await ref.read(notebooksProvider.future);
    if (!context.mounted) return;
    Telemetry.track('warmup_start');
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/warmup'),
        builder: (_) => EditorScreen(
          slug: at.slug,
          index: at.index,
          warmup: words,
          warmupDay: day,
        ),
      ),
    );
  }
}

/// The task above the verse field; ticks off what the draft fulfils.
class WarmupHeader extends StatefulWidget {
  final List<WarmupWord> words;
  final TextEditingController text;

  /// Null while the rhyme dictionary loads.
  final RhymeProfile? profile;
  final VoidCallback onDone;
  const WarmupHeader({
    super.key,
    required this.words,
    required this.text,
    required this.profile,
    required this.onDone,
  });

  @override
  State<WarmupHeader> createState() => _WarmupHeaderState();
}

class _WarmupHeaderState extends State<WarmupHeader> {
  late WarmupProgress _progress = _check();
  bool _reported = false;

  WarmupProgress _check() =>
      checkWarmup(widget.words, widget.text.text, widget.profile);

  @override
  void initState() {
    super.initState();
    widget.text.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
  }

  @override
  void didUpdateWidget(WarmupHeader old) {
    super.didUpdateWidget(old);
    if (old.profile != widget.profile) {
      _progress = _check();
      WidgetsBinding.instance.addPostFrameCallback((_) => _report());
    }
  }

  @override
  void dispose() {
    widget.text.removeListener(_update);
    super.dispose();
  }

  void _update() {
    setState(() => _progress = _check());
    _report();
  }

  void _report() {
    if (!mounted || _reported || !_progress.done) return;
    _reported = true;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = _progress;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (var i = 0; i < widget.words.length; i++)
                _item(widget.words[i].word, p.used[i]),
              _item(
                l.warmupLines(p.lines.clamp(0, kWarmupLines), kWarmupLines),
                p.lines >= kWarmupLines,
              ),
              _item(l.warmupRhyme, p.rhymed),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(String label, bool ok) => Semantics(
    checked: ok,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ok ? Icons.check_circle : Icons.circle_outlined, size: 18),
        const SizedBox(width: 4),
        Text(label),
      ],
    ),
  );
}
