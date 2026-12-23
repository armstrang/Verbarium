/// Check every kingdom, including those whose engines will only be built after a switch.
/// Missing optional fields are allowed in older saves. Present fields must be safe to read.
typedef _Data = Map<String, dynamic>;

bool _number(Object? v) => v is num && v.isFinite;
bool _string(Object? v) => v is String;
bool _fields(_Data d, String keys, bool Function(Object?) check) =>
    keys.split(' ').every((k) => !d.containsKey(k) || check(d[k]));
bool _values(Object? v, bool Function(Object?) check) => v is _Data && v.values.every(check);
bool _numbers(Object? v, [int? size]) => v is List && (size == null || v.length == size) && v.every(_number);
bool _time(Object? v) => v is num && v.abs() <= 8640000000000000;
bool _day(Object? v) => v is String && RegExp(r'^\d{8}$').hasMatch(v);

bool _memory(Object? row) =>
    row is List &&
    (row.length == 6 || row.length == 7) &&
    row.every(_number) &&
    row[0] >= 0 &&
    _time(row[1]) &&
    row[2] >= 0 &&
    row[3] >= 0 &&
    _time(row[4]) &&
    (row[5] == 0 || row[5] == 1) &&
    (row.length == 6 || (row[6] >= 1 && row[6] <= 10));

bool _settings(Object? s) =>
    s is _Data &&
    _fields(s, 'lang realm theme avatar wg', _string) &&
    _fields(s, 'banner', const ['', 'toefl', 'ielts'].contains) &&
    _fields(s, 'perDay music sfx say hp calm onb dn wo', _number) &&
    _fields(s, 'perDay', (v) => v is int && v > 0 && v <= 1000) &&
    _fields(s, 'musicVol', (v) => v is num && v >= 0 && v <= 1) &&
    _fields(s, 'via', (v) => _values(v, _string)) &&
    _fields(s, 'wd', (v) => _values(v, _number));

bool _event(Object? e) =>
    e is _Data &&
    e['k'] is String &&
    _time(e['t']) &&
    _fields(e, 'r a b vs l s', _number) &&
    _fields(e, 'j w f fam m', _string);

bool _quest(Object? q) => q is _Data && q['id'] is String && _number(q['g']) && _number(q['x']) && _number(q['p']);

bool _pairs(Object? v) => _values(v, (p) => _numbers(p, 2));

bool _game(Object? g) =>
    g is _Data &&
    _fields(g, 'n ms bc cr fq rx gn', _number) &&
    _fields(g, 'xp', (v) => v is num && v >= 0 && v <= 9007199254740991) &&
    _fields(g, 'rd gd', _day) &&
    _fields(g, 'title', _string) &&
    _fields(g, 'hv nmx gear jobs feats seen', (v) => v is List && v.every(_string)) &&
    _fields(g, 'eq hid', (v) => _values(v, _string)) &&
    _fields(g, 'hvd vw nm bp', (v) => _values(v, _number)) &&
    _fields(g, 'acc bt', _numbers) &&
    _fields(g, 'wk', _pairs) &&
    _fields(
      g,
      'pf',
      (p) =>
          p is _Data &&
          _fields(p, 'hr', (v) => _numbers(v, 24)) &&
          _fields(p, 'fam', _pairs) &&
          _fields(p, 'sl sq fk ed', _number),
    ) &&
    _fields(g, 'dq wq', (q) => q is _Data && q['q'] is List && (q['q'] as List).every(_quest));

bool _guildExam(Object? e) =>
    e is _Data &&
    _time(e['t']) &&
    _string(e['mode']) &&
    _number(e['tier']) &&
    _number(e['score']) &&
    _fields(e, 'skills', (s) => _values(s, _number));

bool _guild(Object? g) =>
    g is _Data &&
    _fields(g, 'u', (v) => _values(v, _memory)) &&
    _fields(g, '@', (v) => _values(v, _number)) &&
    _fields(g, 'doneDay', (v) => _values(v, _number)) &&
    _fields(g, 'ex', (v) => v is List && v.every(_guildExam));

bool validKingdom(Object? d, int schema) =>
    d is _Data &&
    _fields(d, 'v', (v) => v is int && v >= 1 && v <= schema) &&
    _fields(d, 'rank', (v) => v is int && v >= 0 && v <= 6) &&
    _fields(d, 'stage shaky cool subcool ease placed', _number) &&
    _fields(d, 'set', _settings) &&
    _fields(d, 'game', _game) &&
    _fields(d, 'guild', _guild) &&
    _fields(d, 'mem', (v) => _values(v, _memory)) &&
    _fields(
      d,
      'law',
      (v) => v is _Data && v.entries.every((e) => e.key.startsWith('@') ? e.value == 1 : _memory(e.value)),
    ) &&
    _fields(d, 'log', (v) => _values(v, (r) => _numbers(r, 4))) &&
    _fields(d, 'er', (v) => _values(v, _string)) &&
    _fields(d, 'ret win', _numbers) &&
    _fields(d, 'ev', (v) => v is List && v.every(_event));
