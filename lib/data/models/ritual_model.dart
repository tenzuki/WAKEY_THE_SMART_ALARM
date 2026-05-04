import 'package:uuid/uuid.dart';

class RitualModel {
  RitualModel({
    String? id,
    required this.title,
    required this.time,
    this.done = false,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String title;
  final String time;
  final bool done;

  RitualModel copyWith({String? title, String? time, bool? done}) {
    return RitualModel(
      id: id,
      title: title ?? this.title,
      time: time ?? this.time,
      done: done ?? this.done,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'time': time,
      'done': done,
    };
  }

  factory RitualModel.fromMap(Map map) {
    return RitualModel(
      id: map['id'] as String?,
      title: map['title'] as String,
      time: map['time'] as String,
      done: map['done'] as bool? ?? false,
    );
  }
}
