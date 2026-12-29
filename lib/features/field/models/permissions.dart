/// Backend permission keys the field screens look at (`DefaultRoles` in
/// HAJJ-CC-BE `internal/identity/domain/role.go`).
abstract final class Permission {
  static const taskReadSubtree = 'task.read.subtree';
  static const taskSubmitTest = 'task.submit_test';
  static const taskVerify = 'task.verify';
  static const announcementPublish = 'announcement.publish';
  static const qmsIssueCreate = 'qms.issue.create';
  static const qmsIssueReadSubtree = 'qms.issue.read.subtree';
  static const qmsIssueManage = 'qms.issue.manage';
  static const checklistSubmit = 'checklist.submit';
  static const mediaUpload = 'media.upload';

  static const _ops = [
    taskReadSubtree,
    taskSubmitTest,
    mediaUpload,
    qmsIssueCreate,
    qmsIssueReadSubtree,
    checklistSubmit,
  ];

  static const gm = [..._ops, taskVerify, qmsIssueManage, announcementPublish];
  static const supervisor = [..._ops, taskVerify, qmsIssueManage];

  /// The approved screens let a Camp Manager check the Amirs' tasks. The
  /// backend's default role has no [taskVerify] yet.
  static const campManager = [..._ops, taskVerify, qmsIssueManage];

  /// The approved screens let an Amir finish a task with a photo. The
  /// backend's default role has no [taskSubmitTest] yet.
  static const amir = [
    taskSubmitTest,
    mediaUpload,
    qmsIssueCreate,
    checklistSubmit,
  ];
}
