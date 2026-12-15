import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'storefront_link_stub.dart'
    if (dart.library.js_interop) 'storefront_link_web.dart';
import 'storefront_models.dart';
import 'storefront_settings_copy.dart';

class StorefrontShareLink extends StatefulWidget {
  const StorefrontShareLink({
    super.key,
    required this.profile,
    required this.branchName,
    required this.pageHidden,
  });

  final StorefrontProfile profile;
  final String? branchName;
  final bool pageHidden;

  @override
  State<StorefrontShareLink> createState() => _StorefrontShareLinkState();
}

class _StorefrontShareLinkState extends State<StorefrontShareLink> {
  StorefrontLocale? _language;
  bool _menu = false;

  Future<void> _copy(Uri uri, AppLocalizations l10n) async {
    var message = 'linkCopied';
    try {
      await Clipboard.setData(ClipboardData(text: uri.toString()));
    } on Exception {
      message = 'copyLinkFailed';
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(storefrontSettingsCopy(l10n, message))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = widget.profile;
    final language = _language ?? profile.localeDefault;
    final uri = Uri.https(
      'menu.bizbot.systems',
      '/${language.name}/s/${profile.slug}${_menu ? '/menu' : ''}',
    );
    final names = {
      StorefrontLocale.ar: l10n.storefrontLocaleAr,
      StorefrontLocale.en: l10n.storefrontLocaleEn,
      StorefrontLocale.he: l10n.storefrontLocaleHe,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          storefrontSettingsCopy(l10n, 'shareLink'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(
          '${l10n.storefrontBranchLabel} · ${widget.branchName ?? l10n.storefrontBranchUnlisted}',
        ),
        DropdownButton<StorefrontLocale>(
          key: const Key('storefront-link-language'),
          value: language,
          isExpanded: true,
          items: [
            for (final entry in names.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  '${storefrontSettingsCopy(l10n, 'linkLanguage')} · ${entry.value}',
                ),
              ),
          ],
          onChanged: (value) => setState(() => _language = value),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final direct in [false, true])
              ChoiceChip(
                key: Key(
                  direct ? 'storefront-link-menu' : 'storefront-link-welcome',
                ),
                label: Text(
                  storefrontSettingsCopy(
                    l10n,
                    direct ? 'menuLink' : 'welcomeLink',
                  ),
                ),
                selected: _menu == direct,
                onSelected: (_) => setState(() => _menu = direct),
              ),
          ],
        ),
        SelectionArea(
          child: Text(
            uri.toString(),
            key: const Key('storefront-path'),
            textDirection: TextDirection.ltr,
          ),
        ),
        if (!profile.isPublished)
          Text(storefrontSettingsCopy(l10n, 'publishToShare'))
        else if (widget.pageHidden)
          Text(storefrontSettingsCopy(l10n, 'unavailableToShare')),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              key: const Key('storefront-copy-link'),
              icon: const Icon(Icons.copy),
              label: Text(storefrontSettingsCopy(l10n, 'copyLink')),
              onPressed: profile.isPublished && !widget.pageHidden
                  ? () => _copy(uri, l10n)
                  : null,
            ),
            if (canOpenStorefrontLink)
              TextButton.icon(
                icon: const Icon(Icons.open_in_new),
                label: Text(storefrontSettingsCopy(l10n, 'openLink')),
                onPressed: profile.isPublished
                    ? () => openStorefrontLink(uri)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}
