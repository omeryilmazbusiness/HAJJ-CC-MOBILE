import '../models/field_models.dart';

/// What the sheets offer to choose from.
abstract final class Choices {
  /// What an Amir can report with one tap.
  static const problems = <Problem>[
    Problem('aircon', T('Cooling', 'التبريد'), Severity.high, 'ab', 'ac_unit'),
    Problem('water', T('Water', 'المياه'), Severity.high, 'mw', 'water_point'),
    Problem(
      'electric',
      T('Power', 'الكهرباء'),
      Severity.high,
      'he',
      'power_socket',
    ),
    Problem(
      'bulb',
      T('Light', 'الإضاءة'),
      Severity.normal,
      'lg',
      'ceiling_light',
    ),
    Problem(
      'fire',
      T('Fire safety', 'السلامة'),
      Severity.critical,
      'ns',
      'fire_extinguisher',
    ),
    Problem(
      'toilet',
      T('Toilets', 'المراحيض'),
      Severity.normal,
      'mw',
      'toilet',
    ),
  ];

  /// Ready reasons for "Blocked".
  static const reasons = <Reason>[
    Reason('missing', T('No spare part', 'لا توجد قطعة')),
    Reason('lock', T('Not my authority', 'خارج صلاحيتي')),
    Reason('contractor', T('Contractor absent', 'المقاول غائب')),
    Reason('issue', T('Not safe', 'غير آمن')),
  ];
}
