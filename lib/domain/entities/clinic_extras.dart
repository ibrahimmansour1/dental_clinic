import 'common.dart';

/// Advertising campaign (ad) that brought patients.
class Campaign {
  final String id;
  final String name;
  final double spend;
  final String date; // yyyy-MM-dd
  final String note;
  const Campaign({required this.id, required this.name, this.spend = 0, this.date = '', this.note = ''});
  Campaign copyWith({String? name, double? spend, String? date, String? note}) => Campaign(
      id: id, name: name ?? this.name, spend: spend ?? this.spend, date: date ?? this.date, note: note ?? this.note);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'spend': spend, 'date': date, 'note': note};
  factory Campaign.fromJson(Map<String, dynamic> j) => Campaign(
      id: toStr(j['id']), name: toStr(j['name']), spend: toDouble(j['spend']), date: toStr(j['date']), note: toStr(j['note']));
}

class PortfolioItem {
  /// A case id, or `x:<uuid>` for outside work that is not a registered case.
  final String caseId;
  final bool on;
  final String caption;
  final String title; // outside work only
  final List<String> images; // media ids, outside work only
  const PortfolioItem({required this.caseId, this.on = true, this.caption = '', this.title = '', this.images = const []});

  static const customPrefix = 'x:';
  bool get isCustom => caseId.startsWith(customPrefix);

  factory PortfolioItem.custom({required String id, String title = '', String caption = '', List<String> images = const []}) =>
      PortfolioItem(caseId: '$customPrefix$id', title: title, caption: caption, images: images);

  PortfolioItem copyWith({bool? on, String? caption, String? title, List<String>? images}) => PortfolioItem(
      caseId: caseId, on: on ?? this.on, caption: caption ?? this.caption, title: title ?? this.title, images: images ?? this.images);
  Map<String, dynamic> toJson() => {'caseId': caseId, 'on': on, 'caption': caption, 'title': title, 'images': images};
  factory PortfolioItem.fromJson(Map<String, dynamic> j) => PortfolioItem(
      caseId: toStr(j['caseId']),
      on: j['on'] != false,
      caption: toStr(j['caption']),
      title: toStr(j['title']),
      images: toStrList(j['images']));
}

class Portfolio {
  final String title;
  final String doctor;
  final bool anon; // hide patient name
  final String logo; // media id of the doctor's logo ('' = none)
  final List<PortfolioItem> items; // ordered
  const Portfolio({this.title = '', this.doctor = '', this.anon = true, this.logo = '', this.items = const []});
  bool has(String caseId) => items.any((x) => x.caseId == caseId);
  Portfolio copyWith({String? title, String? doctor, bool? anon, String? logo, List<PortfolioItem>? items}) => Portfolio(
      title: title ?? this.title,
      doctor: doctor ?? this.doctor,
      anon: anon ?? this.anon,
      logo: logo ?? this.logo,
      items: items ?? this.items);
  Map<String, dynamic> toJson() =>
      {'title': title, 'doctor': doctor, 'anon': anon, 'logo': logo, 'items': items.map((e) => e.toJson()).toList()};
  factory Portfolio.fromJson(Map<String, dynamic>? j) => j == null
      ? const Portfolio()
      : Portfolio(
          title: toStr(j['title']),
          doctor: toStr(j['doctor']),
          anon: j['anon'] != false,
          logo: toStr(j['logo']),
          items: toList(j['items'], PortfolioItem.fromJson));
}

/// Device/account settings, admin flags and editable option lists.
class AppSettings {
  final String lang; // ar | en | mix
  final String skin;
  final String mode; // auto | light | dark
  final bool statsEnabled;
  final List<String> clinics;
  final List<String> assistants;
  final List<String> customTypes;
  final Map<String, double> shares; // clinic -> my share %
  final Map<String, bool> features; // feature flag -> enabled (missing = enabled)
  final Map<String, List<String>> lists; // overrides of kDefaultLists
  final List<String> hiddenTypes;
  final String adminSalt;
  final String adminHash; // '' = default password
  final bool demo; // sample data present
  final bool offlineSim; // "try offline mode" switch
  final int lastSync;

  const AppSettings({
    this.lang = 'mix',
    this.skin = 'teal',
    this.mode = 'auto',
    this.statsEnabled = true,
    this.clinics = const [],
    this.assistants = const [],
    this.customTypes = const [],
    this.shares = const {},
    this.features = const {},
    this.lists = const {},
    this.hiddenTypes = const [],
    this.adminSalt = '',
    this.adminHash = '',
    this.demo = false,
    this.offlineSim = false,
    this.lastSync = 0,
  });

  bool feature(String k) => features[k] != false;

  AppSettings copyWith({
    String? lang,
    String? skin,
    String? mode,
    bool? statsEnabled,
    List<String>? clinics,
    List<String>? assistants,
    List<String>? customTypes,
    Map<String, double>? shares,
    Map<String, bool>? features,
    Map<String, List<String>>? lists,
    List<String>? hiddenTypes,
    String? adminSalt,
    String? adminHash,
    bool? demo,
    bool? offlineSim,
    int? lastSync,
  }) =>
      AppSettings(
        lang: lang ?? this.lang,
        skin: skin ?? this.skin,
        mode: mode ?? this.mode,
        statsEnabled: statsEnabled ?? this.statsEnabled,
        clinics: clinics ?? this.clinics,
        assistants: assistants ?? this.assistants,
        customTypes: customTypes ?? this.customTypes,
        shares: shares ?? this.shares,
        features: features ?? this.features,
        lists: lists ?? this.lists,
        hiddenTypes: hiddenTypes ?? this.hiddenTypes,
        adminSalt: adminSalt ?? this.adminSalt,
        adminHash: adminHash ?? this.adminHash,
        demo: demo ?? this.demo,
        offlineSim: offlineSim ?? this.offlineSim,
        lastSync: lastSync ?? this.lastSync,
      );

  Map<String, dynamic> toJson() => {
        'lang': lang,
        'skin': skin,
        'mode': mode,
        'statsEnabled': statsEnabled,
        'clinics': clinics,
        'assistants': assistants,
        'customTypes': customTypes,
        'shares': shares,
        'features': features,
        'lists': lists,
        'hiddenTypes': hiddenTypes,
        'adminSalt': adminSalt,
        'adminHash': adminHash,
        'demo': demo,
        'offlineSim': offlineSim,
        'lastSync': lastSync,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        lang: toStr(j['lang']).isEmpty ? 'mix' : toStr(j['lang']),
        skin: toStr(j['skin']).isEmpty ? 'teal' : toStr(j['skin']),
        mode: toStr(j['mode']).isEmpty ? 'auto' : toStr(j['mode']),
        statsEnabled: j['statsEnabled'] != false,
        clinics: toStrList(j['clinics']),
        assistants: toStrList(j['assistants']),
        customTypes: toStrList(j['customTypes']),
        shares: ((j['shares'] as Map?) ?? {}).map((k, v) => MapEntry('$k', toDouble(v))),
        features: ((j['features'] as Map?) ?? {}).map((k, v) => MapEntry('$k', v != false)),
        lists: ((j['lists'] as Map?) ?? {}).map((k, v) => MapEntry('$k', toStrList(v))),
        hiddenTypes: toStrList(j['hiddenTypes']),
        adminSalt: toStr(j['adminSalt']),
        adminHash: toStr(j['adminHash']),
        demo: j['demo'] == true,
        offlineSim: j['offlineSim'] == true,
        lastSync: toInt(j['lastSync']),
      );
}
