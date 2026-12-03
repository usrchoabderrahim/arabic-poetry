import 'frame_style.dart';
import 'verse.dart';

class Poem {
  const Poem({
    required this.id,
    required this.title,
    required this.poetName,
    required this.date,
    required this.verses,
    this.sourceText = '',
    this.frameStyle = FrameStyle.simple,
    this.useKashida = false,
    this.updatedAt = 0,
  });

  factory Poem.fromJson(Map<String, dynamic> json) => Poem(
    id: json['id'] as String,
    title: json['title'] as String,
    poetName: json['poetName'] as String,
    date: DateTime.parse(json['date'] as String),
    verses: <Verse>[
      for (final verse in json['verses'] as List<dynamic>)
        Verse.fromJson(verse as Map<String, dynamic>),
    ],
    sourceText: json['sourceText'] as String? ?? '',
    frameStyle: FrameStyle.fromName(json['frameStyle'] as String?),
    useKashida: json['useKashida'] as bool? ?? false,
    updatedAt: json['updatedAt'] as int? ?? 0,
  );

  final String id;
  final String title;
  final String poetName;
  final DateTime date;
  final List<Verse> verses;

  /// Exactly what was typed in the editor, separators and invalid lines
  /// included, so that reopening a poem never loses or changes anything.
  final String sourceText;

  final FrameStyle frameStyle;

  /// Kashida is a rendering choice. It never changes [verses].
  final bool useKashida;

  /// When the poem last changed, in milliseconds since 1970. The cloud copy
  /// uses it to tell which side is newer.
  final int updatedAt;

  Poem stamped(int updatedAt) => Poem(
    id: id,
    title: title,
    poetName: poetName,
    date: date,
    verses: verses,
    sourceText: sourceText,
    frameStyle: frameStyle,
    useKashida: useKashida,
    updatedAt: updatedAt,
  );

  /// The date as `yyyy/MM/dd`, with the digits left as they are.
  String get formattedDate =>
      '${_pad(date.year, 4)}/${_pad(date.month, 2)}/${_pad(date.day, 2)}';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'poetName': poetName,
    'date': '${_pad(date.year, 4)}-${_pad(date.month, 2)}-${_pad(date.day, 2)}',
    'sourceText': sourceText,
    'verses': <Map<String, dynamic>>[for (final v in verses) v.toJson()],
    'frameStyle': frameStyle.name,
    'useKashida': useKashida,
    'updatedAt': updatedAt,
  };

  static String _pad(int value, int width) =>
      value.toString().padLeft(width, '0');
}
