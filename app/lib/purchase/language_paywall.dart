import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ol1n_liveops/ol1n_liveops.dart';
import 'package:ol1n_pass/ol1n_pass.dart';
import 'package:ol1n_telemetry/ol1n_telemetry.dart';

import '../l10n/app_localizations.dart';
import 'language_access.dart';

/// Offers the other languages. Resolves to true when they are open.
Future<bool> showLanguagePaywall(BuildContext context, WidgetRef ref) async {
  Telemetry.lockedTap('language');
  Ol1nLiveOps.paywallView();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const LanguagePaywall(),
  );
  final open = ref.read(languageAccessProvider).value?.unlocked ?? false;
  if (!open) Ol1nLiveOps.paywallClosed();
  return open;
}

class LanguagePaywall extends ConsumerStatefulWidget {
  const LanguagePaywall({super.key});

  @override
  ConsumerState<LanguagePaywall> createState() => _LanguagePaywallState();
}

class _LanguagePaywallState extends ConsumerState<LanguagePaywall> {
  late final Future<String?> _price = ref.read(languageStoreProvider).price();
  bool _busy = false;
  String? _message;

  Future<void> _run(Future<void> Function() action, {String? after}) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message = after;
    try {
      await action();
    } on Exception {
      message = l.unlockFailed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    ref.listen(languageAccessProvider, (_, next) {
      if (next.value?.unlocked ?? false) {
        Navigator.of(context).popUntil((r) => r is! ModalBottomSheetRoute);
      }
    });
    final store = ref.read(languageStoreProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: FutureBuilder<String?>(
        future: _price,
        builder: (context, price) {
          final loading = price.connectionState != ConnectionState.done;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.unlockTitle, style: t.headlineSmall),
              const SizedBox(height: 8),
              Text(l.unlockText),
              const SizedBox(height: 20),
              if (loading)
                const Center(child: CircularProgressIndicator())
              else if (price.data case final String p)
                FilledButton(
                  onPressed: _busy ? null : () => _run(store.buy),
                  child: Text(l.unlockBuy(p)),
                )
              else
                Text(l.unlockUnavailable),
              if (ref.read(passAccessProvider).available)
                TextButton(
                  onPressed: _busy ? null : () => _showPass(price.data),
                  child: const Text('Ol1n Pass'),
                ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(
                        ref.read(languageAccessProvider.notifier).restore,
                        after: l.unlockRestored,
                      ),
                child: Text(l.unlockRestore),
              ),
              if (_message case final m?)
                Text(m, textAlign: TextAlign.center, style: t.bodySmall),
            ],
          );
        },
      ),
    );
  }

  void _showPass(String? price) {
    final l = AppLocalizations.of(context);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => PassPaywall(
          appUnlock: price == null
              ? null
              : PassAppUnlock(
                  title: l.unlockTitle,
                  price: price,
                  onBuy: ref.read(languageStoreProvider).buy,
                ),
          // Yearly is not sold.
          showYearly: false,
        ),
      ),
    );
  }
}
