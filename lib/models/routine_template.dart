import 'routine_block.dart';

class RoutineTemplate {
  final String id;
  final String title;
  final List<int> applicableDays; // 0=Sun … 6=Sat
  final List<RoutineBlock> blocks;
  final bool isDefault;

  const RoutineTemplate({
    required this.id,
    required this.title,
    required this.applicableDays,
    required this.blocks,
    this.isDefault = false,
  });

  RoutineTemplate copyWith({
    String? id,
    String? title,
    List<int>? applicableDays,
    List<RoutineBlock>? blocks,
    bool? isDefault,
  }) =>
      RoutineTemplate(
        id: id ?? this.id,
        title: title ?? this.title,
        applicableDays: applicableDays ?? this.applicableDays,
        blocks: blocks ?? this.blocks,
        isDefault: isDefault ?? this.isDefault,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'applicableDays': applicableDays,
        'blocks': blocks.map((b) => b.toJson()).toList(),
        'isDefault': isDefault,
      };

  factory RoutineTemplate.fromJson(Map<String, dynamic> json) =>
      RoutineTemplate(
        id: json['id'] as String,
        title: json['title'] as String,
        applicableDays: List<int>.from(json['applicableDays'] as List),
        blocks: (json['blocks'] as List)
            .map((b) => RoutineBlock.fromJson(b as Map<String, dynamic>))
            .toList(),
        isDefault: json['isDefault'] as bool? ?? false,
      );
}
