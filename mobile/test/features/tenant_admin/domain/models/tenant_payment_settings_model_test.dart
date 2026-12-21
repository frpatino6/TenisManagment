import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_payment_settings_model.dart';

void main() {
  group('TenantPaymentSettingsModel', () {
    test('fromJson parsea configured, isTest, enabled y status', () {
      final model = TenantPaymentSettingsModel.fromJson({
        'configured': true,
        'isTest': false,
        'enabled': true,
        'status': 'ready',
      });

      expect(model.configured, isTrue);
      expect(model.isTest, isFalse);
      expect(model.enabled, isTrue);
      expect(model.status, TenantPaymentStatus.ready);
      expect(model.isReady, isTrue);
      expect(model.statusLabel, 'Cobros online activos');
    });

    test('fromJson con status pendiente y valores por defecto', () {
      final pending = TenantPaymentSettingsModel.fromJson({
        'status': 'pending_configuration',
      });
      expect(pending.configured, isFalse);
      expect(pending.isTest, isTrue);
      expect(pending.enabled, isFalse);
      expect(pending.status, TenantPaymentStatus.pendingConfiguration);
      expect(pending.statusLabel, 'Pendiente de configurar');

      final unknown = TenantPaymentSettingsModel.fromJson({'status': 'otro'});
      expect(unknown.status, TenantPaymentStatus.disabled);
      expect(unknown.statusLabel, 'Cobros online desactivados');
    });
  });

  group('TenantPaymentSettingsUpdate', () {
    test('toJson envía solo llaves modificadas', () {
      final update = TenantPaymentSettingsUpdate(
        pubKey: 'pub_test_nueva',
        integrityKey: maskedPaymentKey,
        eventsKey: '   ',
        isTest: false,
        enableOnlinePayments: true,
      );

      final json = update.toJson();
      expect(json['pubKey'], 'pub_test_nueva');
      expect(json['isTest'], isFalse);
      expect(json['enableOnlinePayments'], isTrue);
      expect(json.containsKey('integrityKey'), isFalse);
      expect(json.containsKey('eventsKey'), isFalse);
    });

    test('toJson omite llaves vacías, nulas o enmascaradas', () {
      final update = TenantPaymentSettingsUpdate(
        pubKey: '',
        integrityKey: maskedPaymentKey,
        eventsKey: null,
        isTest: true,
        enableOnlinePayments: false,
      );

      expect(update.toJson(), {'isTest': true, 'enableOnlinePayments': false});
    });

    test('trim a las llaves enviadas', () {
      final update = TenantPaymentSettingsUpdate(
        pubKey: '  pub_prod_abc  ',
        integrityKey: ' prv_prod_def ',
        eventsKey: ' prod_ghi\n',
        isTest: false,
        enableOnlinePayments: true,
      );

      final json = update.toJson();
      expect(json['pubKey'], 'pub_prod_abc');
      expect(json['integrityKey'], 'prv_prod_def');
      expect(json['eventsKey'], 'prod_ghi');
    });

    test('toString no expone secretos', () {
      final update = TenantPaymentSettingsUpdate(
        pubKey: 'pub_test_secreto_publico',
        integrityKey: 'prv_test_secreto_integridad',
        eventsKey: 'test_secreto_eventos',
        isTest: false,
        enableOnlinePayments: true,
      );

      final text = update.toString();
      expect(text, isNot(contains('pub_test_secreto_publico')));
      expect(text, isNot(contains('prv_test_secreto_integridad')));
      expect(text, isNot(contains('test_secreto_eventos')));
      expect(text, contains('<set>'));
      expect(text, contains('isTest: false'));
    });

    test('toString marca llaves enmascaradas como unchanged', () {
      final update = TenantPaymentSettingsUpdate(
        pubKey: maskedPaymentKey,
        integrityKey: '',
        eventsKey: null,
        isTest: true,
        enableOnlinePayments: false,
      );

      final text = update.toString();
      expect(text, isNot(contains(maskedPaymentKey)));
      expect(text, isNot(contains('<set>')));
      expect(text, contains('<unchanged>'));
    });

    test('isMaskedPaymentKey detecta vacíos y máscara', () {
      expect(isMaskedPaymentKey(null), isTrue);
      expect(isMaskedPaymentKey(''), isTrue);
      expect(isMaskedPaymentKey('   '), isTrue);
      expect(isMaskedPaymentKey(maskedPaymentKey), isTrue);
      expect(isMaskedPaymentKey('pub_test_x'), isFalse);
    });

    test('canEnableOnlinePayments exige configuración o tres llaves', () {
      expect(
        canEnableOnlinePayments(
          configured: true,
          pubKey: maskedPaymentKey,
          integrityKey: maskedPaymentKey,
          eventsKey: maskedPaymentKey,
        ),
        isTrue,
      );
      expect(
        canEnableOnlinePayments(
          configured: false,
          pubKey: 'pub_test_a',
          integrityKey: '',
          eventsKey: 'test_a',
        ),
        isFalse,
      );
      expect(
        canEnableOnlinePayments(
          configured: false,
          pubKey: 'pub_test_a',
          integrityKey: 'prv_test_a',
          eventsKey: 'test_a',
        ),
        isTrue,
      );
    });
  });
}
