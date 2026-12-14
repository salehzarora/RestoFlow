import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/tables/tables_repository.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart';

const _sectionId = '64000000-0000-0000-0000-00000000ec01';
const _tableId = '64000000-0000-0000-0000-000000000001';
const _scope = AdminScope.demo;

// Keep the expected JSON independent of StudioPlan.toJson.
const _wire = {
  'v': 1,
  'w': 1400,
  'h': 900,
  'shape': 2,
  'turn': 1,
  'span': 300,
  'depth': 200,
  'offset': 100,
  'floor': 11,
  'depth3d': true,
  'walls': [
    {'x': 200, 'y': 480, 'l': 300, 't': 18, 'v': 0},
  ],
  'objects': [
    {
      'k': 14,
      'x': 880,
      'y': 450,
      'rot': 1,
      'z': 90,
      'power': 80,
      'tone': 2,
      'angle': -37,
      'reach': 480,
      'label': 'مدخل',
    },
  ],
  'tables': {
    _tableId: {
      'x': 350,
      'y': 250,
      'rot': 2,
      'a': 8,
      'm': 11,
      'chair': 3,
      'tint': 0,
      'leather': 16777215,
    },
  },
};

class _Transport implements SyncRpcTransport {
  _Transport(this.reply);
  final Object? reply;
  final calls = <(String, Map<String, dynamic>)>[];

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add((function, params));
    return reply;
  }

  SupabaseTablesRepository repository() {
    var nonce = 0;
    return SupabaseTablesRepository(
      transport: this,
      scope: _scope,
      currentUserId: () => 'manager',
      nonce: () => ++nonce,
    );
  }
}

Map<String, Object?> _section(String id, Map<String, Object?> fields) => {
  'id': id,
  'name': 'Hall',
  'branch_id': _scope.branchId,
  'is_active': true,
  'room_frame_preset': 'portrait',
  ...fields,
};

void main() {
  test(
    'list_tables distinguishes legacy, new, saved and cleared sections in the active branch',
    () async {
      final transport = _Transport({
        'ok': true,
        'sections': [
          _section('legacy', {}),
          _section('new', {'floor_plan': null, 'floor_plan_revision': 0}),
          _section(_sectionId, {'floor_plan': _wire, 'floor_plan_revision': 3}),
          _section('cleared', {'floor_plan': null, 'floor_plan_revision': 4}),
        ],
      });
      final result = await transport.repository().load();
      final sections = result.fold((s) => s.sections, (f) => fail('$f'));
      expect(transport.calls.single.$1, 'list_tables');
      expect(transport.calls.single.$2, {
        'p_organization_id': _scope.organizationId,
        'p_restaurant_id': _scope.restaurantId,
        'p_branch_id': _scope.branchId,
      });
      expect(sections.map((s) => s.planRevision), [null, 0, 3, 4]);
      expect(sections.map((s) => s.plan?.toJson()), [null, null, _wire, null]);
      final saved = sections[2].copyWith(name: 'Terrace');
      expect(saved.plan?.tables[_tableId]?.x, 350);
      expect(saved.planRevision, 3);
      final cleared = saved.copyWith(clearPlan: true, planRevision: 4);
      expect(cleared.plan, isNull);
      expect(cleared.planRevision, 4);
      expect(cleared.roomFramePreset, TableSectionRoomFramePreset.portrait);
    },
  );

  test(
    'unknown or damaged plans disable editing without hiding legacy placement',
    () async {
      final transport = _Transport({
        'ok': true,
        'sections': [
          for (final entry in <String, Object>{
            'future': {..._wire, 'v': 2},
            'tiny': {..._wire, 'w': 1},
            'badWall': {
              ..._wire,
              'walls': [false],
            },
            'badTable': {
              ..._wire,
              'tables': {_tableId: null},
            },
            'badObject': {..._wire, 'objects': 'invalid'},
            'nonMap': 'invalid',
          }.entries)
            _section(entry.key, {
              'floor_plan': entry.value,
              'floor_plan_revision': 9,
            }),
          _section('negative', {'floor_plan': null, 'floor_plan_revision': -1}),
          _section('text', {'floor_plan': null, 'floor_plan_revision': '0'}),
        ],
      });
      final result = await transport.repository().load();
      final sections = result.fold((s) => s.sections, (f) => fail('$f'));
      expect(sections, hasLength(8));
      for (final section in sections) {
        expect(section.plan, isNull, reason: section.id);
        expect(section.planRevision, isNull, reason: section.id);
        expect(section.roomFramePreset, TableSectionRoomFramePreset.portrait);
      }
    },
  );

  test(
    'save and clear send one scoped compare-and-set each, including explicit null',
    () async {
      final transport = _Transport({'ok': true, 'revision': 4});
      final StudioRepository repository = transport.repository();
      final plan = StudioPlan.tryParse(_wire)!;
      expect(
        (await repository.savePlan(_sectionId, 3, plan)).isSuccess,
        isTrue,
      );
      expect(
        (await repository.savePlan(_sectionId, 4, null)).isSuccess,
        isTrue,
      );
      expect(transport.calls, hasLength(2));
      final ids = <String>{};
      for (final (index, call) in transport.calls.indexed) {
        expect(call.$1, 'set_table_section_plan');
        final request = call.$2['p_client_request_id'] as String;
        expect(
          request,
          matches(
            RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
            ),
          ),
        );
        expect(ids.add(request), isTrue);
        expect(call.$2, {
          'p_organization_id': _scope.organizationId,
          'p_client_request_id': request,
          'p_section_id': _sectionId,
          'p_expected_revision': 3 + index,
          'p_plan': index == 0 ? _wire : null,
        });
      }
    },
  );

  test(
    'stale, invalid, unauthorized or ambiguous writes never retry silently',
    () async {
      for (final (reply, expected) in <(Object?, Matcher)>[
        for (final code in ['conflict', 'invalid_plan'])
          (
            {'ok': false, 'error': code, 'revision': 8},
            isA<AdminConflict>().having((f) => f.message, 'code', code),
          ),
        (
          {'ok': false, 'error': 'permission_denied'},
          isA<AdminPermissionDenied>(),
        ),
        (null, isA<AdminTransient>()),
      ]) {
        final transport = _Transport(reply);
        final result = await transport.repository().savePlan(
          _sectionId,
          7,
          null,
        );
        expect(
          result.fold((_) => fail('unexpected success'), (f) => f),
          expected,
        );
        expect(transport.calls.single.$2['p_expected_revision'], 7);
      }
    },
  );
}
