import 'package:flutter/widgets.dart';

/// The navigator reads this synchronously before leaving a setting. A write
/// in progress blocks leaving, while a draft or unresolved result requires
/// confirmation. Neither check unlocks editors nor replays a request.
class StorefrontSettingsGuard {
  final _editors = <StorefrontDraft<StatefulWidget>>{};

  bool get busy => _editors.any((editor) => editor.writing);
  bool get hasUncertainResult => _editors.any((editor) => editor.uncertain);
  bool get hasPendingChanges =>
      _editors.any((editor) => editor.hasDraft || editor.uncertain);

  Widget wrap(Widget child) => _Scope(guard: this, child: child);
}

class _Scope extends InheritedWidget {
  const _Scope({required this.guard, required super.child});

  final StorefrontSettingsGuard guard;

  @override
  bool updateShouldNotify(_Scope oldWidget) => guard != oldWidget.guard;
}

/// Each independently mounted form keeps ownership of its draft, upload
/// and retry receipt. Only navigation flags are shared.
mixin StorefrontDraft<T extends StatefulWidget> on State<T> {
  StorefrontSettingsGuard? _guard;

  bool get writing;
  bool get hasDraft => false;
  bool get uncertain => false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.dependOnInheritedWidgetOfExactType<_Scope>()?.guard;
    if (_guard == next) return;
    _guard?._editors.remove(this);
    _guard = next;
    _guard?._editors.add(this);
  }

  @override
  void dispose() {
    _guard?._editors.remove(this);
    super.dispose();
  }
}
