class Entry {
  final String id;
  final DateTime ts;
  final String text;
  final String tag;

  Entry({required this.id, required this.ts, required this.text, required this.tag});

  Map<String, dynamic> toJson() => {
        'id': id,
        'ts': ts.millisecondsSinceEpoch,
        'text': text,
        'tag': tag,
      };

  static Entry fromJson(Map<String, dynamic> m) => Entry(
        id: m['id'] as String,
        ts: DateTime.fromMillisecondsSinceEpoch(m['ts'] as int),
        text: m['text'] as String? ?? '',
        tag: m['tag'] as String? ?? '日常',
      );
}

/// 待办：备忘录里的一条。
///
/// 和 [Entry]（记录）刻意分开：记录是"已经发生的想法"，写完就定稿；
/// 待办是"给自己的承诺"，只有做完 / 没做完两种状态，还能被勾掉。
class Todo {
  final String id;
  String text;
  bool done;
  final DateTime createdAt;
  DateTime? doneAt;

  Todo({
    required this.id,
    required this.text,
    this.done = false,
    required this.createdAt,
    this.doneAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'done': done,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'doneAt': doneAt?.millisecondsSinceEpoch,
      };

  static Todo fromJson(Map<String, dynamic> m) => Todo(
        id: (m['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
        text: m['text'] as String? ?? '',
        done: m['done'] as bool? ?? false,
        createdAt: DateTime.fromMillisecondsSinceEpoch((m['createdAt'] as num?)?.toInt() ?? 0),
        doneAt: (m['doneAt'] as num?) == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch((m['doneAt'] as num).toInt()),
      );
}

/// 能力节点。
/// level 1 = 小节点（日常推进），level 2 = 大节点（突破 / 里程碑）
class Node {
  final String id;
  DateTime date;
  int level;
  String note;

  Node({required this.id, required this.date, required this.level, required this.note});

  bool get isBig => level == 2;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.millisecondsSinceEpoch,
        'level': level,
        'note': note,
      };

  static Node fromJson(Map<String, dynamic> m) => Node(
        id: (m['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
        date: DateTime.fromMillisecondsSinceEpoch((m['date'] as num?)?.toInt() ?? 0),
        level: (m['level'] as num?)?.toInt() ?? 1,
        note: m['note'] as String? ?? '',
      );
}

class Skill {
  final String id;
  final String name;
  int percent;
  List<Node> nodes;
  String note;

  Skill({
    required this.id,
    required this.name,
    required this.percent,
    required this.nodes,
    required this.note,
  });

  int get breakthroughs => nodes.where((n) => n.isBig).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'percent': percent,
        'nodes': nodes.map((e) => e.toJson()).toList(),
        'note': note,
      };

  static Skill fromJson(Map<String, dynamic> m) => Skill(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        percent: (m['percent'] as num?)?.toInt() ?? 0,
        nodes: _parseNodes(m['nodes']),
        note: m['note'] as String? ?? '',
      );

  /// 兼容 v0.1 的旧格式：nodes 是 List&lt;int&gt;，0=空 1=普通 2=突破。
  /// 旧数据没有日期，按位置向前推 7 天一个，让时间线看起来连续。
  static List<Node> _parseNodes(dynamic raw) {
    if (raw is! List) return [];
    final now = DateTime.now();
    final out = <Node>[];
    for (var i = 0; i < raw.length; i++) {
      final e = raw[i];
      if (e is num) {
        final v = e.toInt();
        if (v == 0) continue;
        out.add(Node(
          id: 'migrated-$i-${now.microsecondsSinceEpoch}',
          date: now.subtract(Duration(days: (raw.length - 1 - i) * 7)),
          level: v >= 2 ? 2 : 1,
          note: '',
        ));
      } else if (e is Map) {
        out.add(Node.fromJson(e.cast<String, dynamic>()));
      }
    }
    return out;
  }
}

class Profile {
  String name;
  String motto;
  String site;
  String city;
  String field;

  /// 头像：base64 编码的图片字节，空串表示用首字占位
  String avatar;

  Profile({
    required this.name,
    required this.motto,
    required this.site,
    required this.city,
    required this.field,
    this.avatar = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'motto': motto,
        'site': site,
        'city': city,
        'field': field,
        'avatar': avatar,
      };

  static Profile fromJson(Map<String, dynamic> m) => Profile(
        name: m['name'] as String? ?? '',
        motto: m['motto'] as String? ?? '',
        site: m['site'] as String? ?? '',
        city: m['city'] as String? ?? '',
        field: m['field'] as String? ?? '',
        avatar: m['avatar'] as String? ?? '',
      );
}
