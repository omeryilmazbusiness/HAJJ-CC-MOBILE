import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/features/auth/models/auth_models.dart';
import 'package:hajj_cc_mobile/features/auth/state/field_role.dart';
import 'package:hajj_cc_mobile/features/gm/data/gm_mock_data.dart';
import 'package:hajj_cc_mobile/features/gm/models/gm_models.dart';
import 'package:hajj_cc_mobile/features/gm/state/gm_controller.dart';
import 'package:hajj_cc_mobile/features/supervisor/data/supervisor_mock_data.dart';

final _scenarios = {
  'Sector GM': GmMockData.scenario,
  'Region Supervisor': SupervisorMockData.scenario,
};

/// Region of a "Camp N" name, from the scenario's camp completion list.
GmRegion? _regionOfCamp(GmScenario s, String camp) {
  for (final entry in s.campCompletions.entries) {
    if (entry.value.any((c) => 'Camp ${c.$1}' == camp)) return entry.key;
  }
  return null;
}

UserProfile _user(String roleName, int level, String scopeType) => UserProfile(
  id: 'u1',
  email: 'u@emaar.sa',
  phone: null,
  fullName: 'User',
  status: 'active',
  passwordChangeRequired: false,
  scopeVersion: 1,
  tenant: const TenantInfo(slug: 'emaar', name: 'EMAAR'),
  roles: [
    RoleGrant(
      id: 'g1',
      roleId: 'r1',
      roleName: roleName,
      level: level,
      scopeType: scopeType,
    ),
  ],
  permissions: const [],
);

void main() {
  group('mock data is consistent', () {
    _scenarios.forEach((name, s) {
      test('$name: camps, people and ids agree', () {
        final tasks = s.tasks();
        final issues = s.issues();
        final team = s.team();
        final ids = <String>{};
        for (final id in [
          ...tasks.map((t) => t.id),
          ...issues.map((i) => i.id),
          ...team.map((m) => m.id),
        ]) {
          expect(ids.add(id), isTrue, reason: 'duplicate id $id');
        }
        for (final m in team) {
          if (m.campName != null) {
            expect(_regionOfCamp(s, m.campName!), m.region, reason: m.name);
          }
        }
        for (final t in tasks) {
          if (t.campName.startsWith('Camp ')) {
            expect(_regionOfCamp(s, t.campName), t.region, reason: t.id);
          }
          if (t.assigneeId != s.viewerId) {
            final m = team.firstWhere(
              (m) => m.id == t.assigneeId,
              orElse: () => throw StateError('${t.id}: unknown assignee'),
            );
            expect(m.name, t.assigneeName, reason: t.id);
            // Amirs hold no task permissions in the backend.
            expect(m.role, isNot(GmTeamRole.amir), reason: t.id);
          }
          // Only GPM creates and assigns tasks.
          expect(t.assignedByName, contains('(GPM)'), reason: t.id);
        }
        for (final i in issues) {
          expect(_regionOfCamp(s, i.campName), i.region, reason: i.id);
        }
        final campsListed = s.campCompletions.values.fold<int>(
          0,
          (n, c) => n + c.length,
        );
        expect(campsListed, s.totalCamps);
      });
    });

    test('the Sector GM sees the Supervisor\'s region exactly as they do', () {
      final gm = GmController();
      final sup = GmController(scenario: SupervisorMockData.scenario);
      final omar = gm.memberById(SupervisorMockData.selfId)!;
      expect(omar.name, SupervisorMockData.supervisorName);
      expect(gm.openTasksFor(omar), sup.totalOpenTasksCount);
      expect(gm.openIssuesFor(omar), sup.totalOpenIssuesInScope);
      expect(
        gm.overdueTasksFor(omar),
        sup.tasks.where((t) => t.isOverdue).length,
      );
      for (final m in sup.team) {
        final same = gm.memberById(m.id)!;
        expect(same.name, m.name);
        expect(gm.openTasksFor(same), sup.openTasksFor(m), reason: m.name);
        expect(gm.openIssuesFor(same), sup.openIssuesFor(m), reason: m.name);
      }
      final allTime = SupervisorMockData.scenario.rangeProgramStats['all_time']!;
      expect(omar.cahiziyeProgress, allTime[GmProgram.cahiziye]);
      expect(omar.imtithalProgress, allTime[GmProgram.imtithal]);
      expect(omar.qAndQProgress, allTime[GmProgram.qAndQ]);
    });
  });

  group('actions follow backend permissions', () {
    test('GM submits own task for test; team RTT task is verified', () {
      final c = GmController();
      final own = c.tasks.firstWhere((t) => t.assignedToMe && t.isActive);
      final team = c.tasks.firstWhere((t) => !t.assignedToMe && t.isActive);
      expect(c.canSubmitForTest(own), isTrue);
      expect(c.canSubmitForTest(team), isFalse);
      c.submitTaskForTest(
        taskId: own.id,
        evidence: GmEvidence(
          id: 'e1',
          capturedAt: DateTime(2026),
          locationLabel: 'x',
          coordinates: 'y',
          source: 'camera',
        ),
      );
      expect(c.taskById(own.id)!.status, GmTaskStatus.readyToTest);
      // Own RTT task waits for its verifier.
      expect(c.canVerify(c.taskById(own.id)!), isFalse);

      final rtt = c.tasks.firstWhere(
        (t) => !t.assignedToMe && t.status == GmTaskStatus.readyToTest,
      );
      c.verifyTask(rtt.id);
      expect(c.taskById(rtt.id)!.status, GmTaskStatus.done);
    });

    GmEvidence shot({bool isVideo = false}) => GmEvidence(
      id: 'e1',
      capturedAt: DateTime(2026),
      locationLabel: 'x',
      coordinates: 'y',
      source: 'camera',
      isVideo: isVideo,
    );

    test('issue flow: open → acknowledged → in review with a photo', () {
      final c = GmController();
      final id = c.issues.firstWhere((i) => i.status == GmIssueStatus.open).id;
      // Not from open, and never without a photo of the fixed state.
      expect(c.submitForReview(issueId: id, evidences: [shot()]), isFalse);
      c.acknowledgeIssue(id);
      expect(c.submitForReview(issueId: id, evidences: const []), isFalse);
      expect(
        c.submitForReview(issueId: id, evidences: [shot(isVideo: true)]),
        isFalse,
      );
      expect(c.issueById(id)!.status, GmIssueStatus.acknowledged);
      expect(c.submitForReview(issueId: id, evidences: [shot()]), isTrue);
      expect(c.issueById(id)!.isInReview, isTrue);
      // Waiting for the GPM: neither sent again nor blocked.
      expect(c.canEscalate(c.issueById(id)!), isFalse);
      expect(c.submitForReview(issueId: id, evidences: [shot()]), isFalse);
    });

    test('a blocked issue climbs one level and keeps every reason', () {
      final sup = GmController(scenario: SupervisorMockData.scenario);
      final power = sup.issueById('sv-iss-10')!;
      expect(power.isBlockedBelow, isTrue);
      sup.escalateIssue(issueId: power.id, reason: '  ');
      expect(sup.issueById(power.id)!.isEscalated, isFalse);
      sup.escalateIssue(issueId: power.id, reason: 'No spare board');
      final sent = sup.issueById(power.id)!;
      expect(sent.escalatedTo, 'GM');
      expect(sent.blocks.map((b) => b.role), ['Camp Manager', 'Supervisor']);
      // The GM gets what the Supervisor sent up, with both reasons.
      final gm = GmController().issueById('sv-iss-5')!;
      expect(gm.assignedToMe, isTrue);
      expect(gm.isBlockedBelow, isTrue);
      expect(gm.blocks, hasLength(2));
    });

    test('only roles with announcement.publish can publish', () {
      final gm = GmController();
      expect(gm.publishAnnouncement(title: 'T', body: 'B'), isTrue);
      final sup = GmController(scenario: SupervisorMockData.scenario);
      expect(sup.publishAnnouncement(title: 'T', body: 'B'), isFalse);
      // Backend permissions of the signed-in user override the mock role.
      final granted = GmController(
        scenario: SupervisorMockData.scenario.withPermissions([
          ...GmPermission.regionSupervisor,
          GmPermission.announcementPublish,
        ]),
      );
      expect(granted.publishAnnouncement(title: 'T', body: 'B'), isTrue);
    });
  });

  group('role routing', () {
    test('backend role names map to the field-leader interfaces', () {
      expect(
        fieldLeaderRoleOf(_user('Sector GM', 20, 'sector')),
        FieldLeaderRole.sectorGm,
      );
      expect(
        fieldLeaderRoleOf(_user('Region Supervisor', 30, 'region')),
        FieldLeaderRole.regionSupervisor,
      );
      expect(fieldLeaderRoleOf(_user('Field Test Engineer', 35, 'region')),
          isNull);
      expect(fieldLeaderRoleOf(_user('GPM', 10, 'company')), isNull);
      expect(
        fieldLeaderRoleOf(_user('Camp Manager', 40, 'camp')),
        FieldLeaderRole.campManager,
      );
      expect(
        fieldLeaderRoleOf(_user('Amir', 50, 'tent')),
        FieldLeaderRole.amir,
      );
    });
  });
}
