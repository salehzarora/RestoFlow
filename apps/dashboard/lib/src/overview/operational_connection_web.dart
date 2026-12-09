import 'dart:js_interop';

@JS('navigator.onLine')
external bool get operationalOnline;

@JS('window.addEventListener')
external void _listen(JSString event, JSFunction listener);

@JS('window.removeEventListener')
external void _remove(JSString event, JSFunction listener);

void Function() listenOperationalConnection(void Function(bool) onChange) {
  final listener = ((JSAny? _) => onChange(operationalOnline)).toJS;
  _listen('online'.toJS, listener);
  _listen('offline'.toJS, listener);
  return () {
    _remove('online'.toJS, listener);
    _remove('offline'.toJS, listener);
  };
}
