import 'dart:js_interop';

const canOpenStorefrontLink = true;

@JS('window.open')
external void _open(JSString url, JSString target, JSString features);

void openStorefrontLink(Uri url) =>
    _open(url.toString().toJS, '_blank'.toJS, 'noopener,noreferrer'.toJS);
