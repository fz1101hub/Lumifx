import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/hue/bridge_http_client.dart';

class _Certificate implements X509Certificate {
  _Certificate(this.subject, List<int> der) : der = Uint8List.fromList(der);

  @override
  final String subject;

  @override
  final Uint8List der;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('only the bridge that was paired is trusted, by its certificate', () {
    final own = _Certificate('/C=NL/CN=ecb5fa', [1]);
    final pin = BridgeCertificatePin(host: '10.0.0.2', bridgeId: 'ECB5FA');
    expect(pin.accepts(own, '10.0.0.3', 443), isFalse,
        reason: 'another address');
    expect(pin.fingerprint, isNull);
    expect(pin.accepts(_Certificate('/C=NL/CN=other', [1]), '10.0.0.2', 443),
        isFalse);
    expect(pin.mismatch, CertificateMismatch.differentDevice);
    pin.reset();
    expect(pin.accepts(own, '10.0.0.2', 443), isTrue);
    expect(pin.fingerprint, isNotNull);

    // The same name with another key: someone in between.
    expect(pin.accepts(_Certificate('/C=NL/CN=ecb5fa', [2]), '10.0.0.2', 443),
        isFalse);
    expect(pin.mismatch, CertificateMismatch.differentCertificate);

    // And so at the next launch, with what was kept.
    final later = BridgeCertificatePin(
        host: '10.0.0.2', bridgeId: 'ECB5FA', fingerprint: pin.fingerprint);
    expect(later.accepts(own, '10.0.0.2', 443), isTrue);
    expect(later.accepts(_Certificate('/C=NL/CN=ecb5fa', [2]), '10.0.0.2', 443),
        isFalse);
  });
}
