import '../text/fold.dart';

/// A reference value stored by [key] and shown in the reader's language.
class Labeled {
  const Labeled(this.key, this.fr, this.ar);

  final String key;
  final String fr;
  final String ar;

  String label(String lang) => lang == 'ar' ? ar : fr;
}

/// A titled group of skills (B2 sections).
class SkillGroup {
  const SkillGroup(this.title, this.skills);

  final Labeled title;
  final List<Labeled> skills;
}

/// Reference lists picked in forms (B1, B2, C1, C3). Values are stored by key;
/// something the user typed is stored as `~text` (see [Catalog.custom]).
abstract final class Catalog {
  /// Prefix of values typed by the user instead of picked from a list.
  static const customPrefix = '~';

  static String custom(String text) => '$customPrefix${text.trim()}';

  static bool isCustom(String value) => value.startsWith(customPrefix);

  /// Display text of [value] from [list]: its label, or the typed text.
  static String labelOf(List<Labeled> list, String value, String lang) {
    if (isCustom(value)) return value.substring(customPrefix.length);
    for (final item in list) {
      if (item.key == value) return item.label(lang);
    }
    return value;
  }

  /// Items whose French or Arabic label contains every word of [query].
  static List<Labeled> search(List<Labeled> list, String query) {
    final words = foldText(query).split(' ').where((w) => w.isNotEmpty);
    if (words.isEmpty) return list;
    return [
      for (final item in list)
        if (words.every(foldText('${item.fr} ${item.ar}').contains)) item,
    ];
  }

  static const skillGroups = [
    SkillGroup(Labeled('service', 'Service', 'الخدمة'), [
      Labeled('service', 'Service', 'خدمة الطاولات'),
      Labeled('cashier', 'Caisse', 'الصندوق'),
      Labeled('barista', 'Barista', 'باريستا'),
      Labeled('dishwashing', 'Plonge', 'غسل الأواني'),
    ]),
    SkillGroup(Labeled('events', 'Événements', 'الفعاليات'), [
      Labeled('reception', 'Accueil', 'الاستقبال'),
      Labeled('host', 'Hôte·sse', 'مضيف(ة)'),
      Labeled('logistics', 'Logistique', 'اللوجستيك'),
      Labeled('animation', 'Animation', 'التنشيط'),
    ]),
    SkillGroup(Labeled('tutoring', 'Tutorat', 'الدروس الخصوصية'), [
      Labeled('math', 'Cours de maths', 'دروس الرياضيات'),
      Labeled('physics', 'Physique', 'الفيزياء'),
      Labeled('english', 'Anglais', 'الإنجليزية'),
    ]),
    SkillGroup(Labeled('tech', 'Tech et vente', 'التقنية والبيع'), [
      Labeled('excel', 'Excel', 'إكسل'),
      Labeled('video', 'Montage vidéo', 'مونتاج الفيديو'),
      Labeled('social', 'Réseaux sociaux', 'مواقع التواصل'),
      Labeled('sales', 'Vente', 'البيع'),
    ]),
  ];

  static final skills = [for (final g in skillGroups) ...g.skills];

  static String skill(String value, String lang) =>
      labelOf(skills, value, lang);

  static const studyYears = [
    Labeled('l1', 'Licence 1', 'ليسانس 1'),
    Labeled('l2', 'Licence 2', 'ليسانس 2'),
    Labeled('l3', 'Licence 3', 'ليسانس 3'),
    Labeled('m1', 'Master 1', 'ماستر 1'),
    Labeled('m2', 'Master 2', 'ماستر 2'),
    Labeled('phd', 'Doctorat', 'دكتوراه'),
    Labeled('other', 'Autre', 'أخرى'),
  ];

  static const languages = [
    Labeled('ar', 'Arabe', 'العربية'),
    Labeled('fr', 'Français', 'الفرنسية'),
    Labeled('en', 'Anglais', 'الإنجليزية'),
    Labeled('ber', 'Tamazight', 'الأمازيغية'),
  ];

  static const activities = [
    Labeled('food', 'Café / restauration', 'مقهى / مطعم'),
    Labeled('shop', 'Commerce / boutique', 'تجارة / متجر'),
    Labeled('association', 'Association', 'جمعية'),
    Labeled('events', 'Événementiel', 'تنظيم الفعاليات'),
    Labeled('individual', 'Particulier', 'فرد / عائلة'),
    Labeled('other', 'Autre', 'أخرى'),
  ];

  static const fields = [
    Labeled('cs', 'Informatique', 'الإعلام الآلي'),
    Labeled('ai', 'Intelligence artificielle', 'الذكاء الاصطناعي'),
    Labeled('math', 'Mathématiques', 'الرياضيات'),
    Labeled('physics', 'Physique', 'الفيزياء'),
    Labeled('chemistry', 'Chimie', 'الكيمياء'),
    Labeled('biology', 'Biologie', 'البيولوجيا'),
    Labeled('medicine', 'Médecine', 'الطب'),
    Labeled('pharmacy', 'Pharmacie', 'الصيدلة'),
    Labeled('dentistry', 'Médecine dentaire', 'طب الأسنان'),
    Labeled('nursing', 'Sciences infirmières', 'علوم التمريض'),
    Labeled('law', 'Droit', 'الحقوق'),
    Labeled('economics', 'Sciences économiques', 'العلوم الاقتصادية'),
    Labeled('management', 'Gestion', 'علوم التسيير'),
    Labeled('commerce', 'Sciences commerciales', 'العلوم التجارية'),
    Labeled('finance', 'Finance et comptabilité', 'المالية والمحاسبة'),
    Labeled('marketing', 'Marketing', 'التسويق'),
    Labeled('english', 'Langue anglaise', 'اللغة الإنجليزية'),
    Labeled('french', 'Langue française', 'اللغة الفرنسية'),
    Labeled('arabic', 'Langue et littérature arabes', 'اللغة والأدب العربي'),
    Labeled('translation', 'Traduction', 'الترجمة'),
    Labeled('political', 'Sciences politiques', 'العلوم السياسية'),
    Labeled('islamic', 'Sciences islamiques', 'العلوم الإسلامية'),
    Labeled('psychology', 'Psychologie', 'علم النفس'),
    Labeled('sociology', 'Sociologie', 'علم الاجتماع'),
    Labeled('history', 'Histoire', 'التاريخ'),
    Labeled('media', 'Journalisme et communication', 'الإعلام والاتصال'),
    Labeled('architecture', 'Architecture', 'الهندسة المعمارية'),
    Labeled('civil', 'Génie civil', 'الهندسة المدنية'),
    Labeled('mechanical', 'Génie mécanique', 'الهندسة الميكانيكية'),
    Labeled('electrical', 'Électrotechnique', 'الكهروتقنية'),
    Labeled('electronics', 'Électronique', 'الإلكترونيك'),
    Labeled('telecom', 'Télécommunications', 'الاتصالات'),
    Labeled('agronomy', 'Agronomie', 'العلوم الفلاحية'),
    Labeled('sport', 'Sciences du sport (STAPS)', 'علوم الرياضة'),
    Labeled('arts', 'Arts', 'الفنون'),
    Labeled('tourism', 'Tourisme et hôtellerie', 'السياحة والفندقة'),
  ];

  static const universities = [
    Labeled('alger1', 'Université d’Alger 1', 'جامعة الجزائر 1'),
    Labeled('alger2', 'Université d’Alger 2', 'جامعة الجزائر 2'),
    Labeled('alger3', 'Université d’Alger 3', 'جامعة الجزائر 3'),
    Labeled(
      'usthb',
      'USTHB (Bab Ezzouar)',
      'جامعة هواري بومدين للعلوم والتكنولوجيا',
    ),
    Labeled(
      'ensia',
      'ENSIA (intelligence artificielle)',
      'المدرسة الوطنية العليا للذكاء الاصطناعي',
    ),
    Labeled(
      'esi',
      'ESI (informatique, Oued Smar)',
      'المدرسة الوطنية العليا للإعلام الآلي',
    ),
    Labeled(
      'enp',
      'École nationale polytechnique',
      'المدرسة الوطنية المتعددة التقنيات',
    ),
    Labeled('ensm', 'ENS de mathématiques', 'المدرسة الوطنية العليا للرياضيات'),
    Labeled(
      'epau',
      'EPAU (architecture)',
      'المدرسة المتعددة التقنيات للهندسة المعمارية والعمران',
    ),
    Labeled('ens_kouba', 'ENS de Kouba', 'المدرسة العليا للأساتذة بالقبة'),
    Labeled(
      'esc',
      'École supérieure de commerce (Koléa)',
      'المدرسة العليا للتجارة (القليعة)',
    ),
    Labeled(
      'ensa',
      'ENSA (agronomie, El Harrach)',
      'المدرسة الوطنية العليا للفلاحة',
    ),
    Labeled('blida1', 'Université Blida 1', 'جامعة البليدة 1'),
    Labeled('blida2', 'Université Blida 2', 'جامعة البليدة 2'),
    Labeled('boumerdes', 'Université de Boumerdès', 'جامعة بومرداس'),
    Labeled('tizi', 'Université de Tizi Ouzou', 'جامعة تيزي وزو'),
    Labeled('bejaia', 'Université de Béjaïa', 'جامعة بجاية'),
    Labeled('bouira', 'Université de Bouira', 'جامعة البويرة'),
    Labeled('setif1', 'Université Sétif 1', 'جامعة سطيف 1'),
    Labeled('setif2', 'Université Sétif 2', 'جامعة سطيف 2'),
    Labeled('bba', 'Université de Bordj Bou Arréridj', 'جامعة برج بوعريريج'),
    Labeled('msila', 'Université de M’Sila', 'جامعة المسيلة'),
    Labeled('batna1', 'Université Batna 1', 'جامعة باتنة 1'),
    Labeled('batna2', 'Université Batna 2', 'جامعة باتنة 2'),
    Labeled('biskra', 'Université de Biskra', 'جامعة بسكرة'),
    Labeled('khenchela', 'Université de Khenchela', 'جامعة خنشلة'),
    Labeled('oeb', 'Université d’Oum El Bouaghi', 'جامعة أم البواقي'),
    Labeled('constantine1', 'Université Constantine 1', 'جامعة قسنطينة 1'),
    Labeled('constantine2', 'Université Constantine 2', 'جامعة قسنطينة 2'),
    Labeled('constantine3', 'Université Constantine 3', 'جامعة قسنطينة 3'),
    Labeled('annaba', 'Université d’Annaba', 'جامعة عنابة'),
    Labeled('skikda', 'Université de Skikda', 'جامعة سكيكدة'),
    Labeled('guelma', 'Université de Guelma', 'جامعة قالمة'),
    Labeled('souk_ahras', 'Université de Souk Ahras', 'جامعة سوق أهراس'),
    Labeled('tebessa', 'Université de Tébessa', 'جامعة تبسة'),
    Labeled('jijel', 'Université de Jijel', 'جامعة جيجل'),
    Labeled('mila', 'Centre universitaire de Mila', 'المركز الجامعي ميلة'),
    Labeled('el_tarf', 'Université d’El Tarf', 'جامعة الطارف'),
    Labeled('oran1', 'Université Oran 1', 'جامعة وهران 1'),
    Labeled('oran2', 'Université Oran 2', 'جامعة وهران 2'),
    Labeled('usto', 'USTO (Oran)', 'جامعة العلوم والتكنولوجيا بوهران'),
    Labeled('tlemcen', 'Université de Tlemcen', 'جامعة تلمسان'),
    Labeled('sba', 'Université de Sidi Bel Abbès', 'جامعة سيدي بلعباس'),
    Labeled('mostaganem', 'Université de Mostaganem', 'جامعة مستغانم'),
    Labeled('mascara', 'Université de Mascara', 'جامعة معسكر'),
    Labeled('relizane', 'Université de Relizane', 'جامعة غليزان'),
    Labeled(
      'ain_temouchent',
      'Université d’Aïn Témouchent',
      'جامعة عين تيموشنت',
    ),
    Labeled('saida', 'Université de Saïda', 'جامعة سعيدة'),
    Labeled('tiaret', 'Université de Tiaret', 'جامعة تيارت'),
    Labeled('chlef', 'Université de Chlef', 'جامعة الشلف'),
    Labeled(
      'khemis_miliana',
      'Université de Khemis Miliana',
      'جامعة خميس مليانة',
    ),
    Labeled('medea', 'Université de Médéa', 'جامعة المدية'),
    Labeled('djelfa', 'Université de Djelfa', 'جامعة الجلفة'),
    Labeled('laghouat', 'Université de Laghouat', 'جامعة الأغواط'),
    Labeled('ghardaia', 'Université de Ghardaïa', 'جامعة غرداية'),
    Labeled('ouargla', 'Université d’Ouargla', 'جامعة ورقلة'),
    Labeled('el_oued', 'Université d’El Oued', 'جامعة الوادي'),
    Labeled('bechar', 'Université de Béchar', 'جامعة بشار'),
    Labeled('adrar', 'Université d’Adrar', 'جامعة أدرار'),
    Labeled('tamanrasset', 'Université de Tamanrasset', 'جامعة تمنراست'),
    Labeled(
      'tipaza',
      'Centre universitaire de Tipaza',
      'المركز الجامعي تيبازة',
    ),
    Labeled('tissemsilt', 'Université de Tissemsilt', 'جامعة تيسمسيلت'),
    Labeled(
      'el_bayadh',
      'Centre universitaire d’El Bayadh',
      'المركز الجامعي البيض',
    ),
    Labeled('naama', 'Centre universitaire de Naâma', 'المركز الجامعي النعامة'),
  ];
}
