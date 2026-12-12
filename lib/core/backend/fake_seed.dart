part of 'fake_backend.dart';

/// Ids of the sample accounts. A fake sign-in with `yasmine@example.com`
/// (student) or `cafe@example.com` (employer) opens them in the preview.
abstract final class FakeSeed {
  static const student = 'fake-yasmine@example.com';
  static const otherStudent = 'seed-sara';
  static const employer = 'fake-cafe@example.com';
  static const unverifiedEmployer = 'seed-haddad';

  static const batna = 123;
  static const tazoult = 171;
  static const fesdis = 136;
  static const ouedChaaba = 154;
}

extension on FakeBackend {
  DateTime _day(int offset) {
    final t = now();
    return DateTime(t.year, t.month, t.day + offset);
  }

  /// The next [weekday] (1 = Monday) strictly after today.
  DateTime _next(int weekday) {
    var offset = 1;
    while (_day(offset).weekday != weekday) {
      offset++;
    }
    return _day(offset);
  }

  DateTime _ago({int days = 0, int hours = 0, int minutes = 0}) =>
      now().subtract(Duration(days: days, hours: hours, minutes: minutes));

  static WeekGrid _grid(Map<int, List<DaySlot>> cells) {
    var g = const WeekGrid();
    cells.forEach((day, slots) {
      for (final s in slots) {
        if (!g.has(day, s)) g = g.toggle(day, s);
      }
    });
    return g;
  }

  void _employer(String id, String phone, EmployerProfile p) {
    _phones[id] = phone;
    _employers[id] = p;
  }

  void _student(String id, String phone, StudentProfile p) {
    _phones[id] = phone;
    _students[id] = p;
  }

  void _post(
    String id,
    String employer,
    DateTime created,
    PostDraft d, {
    PostStatus status = PostStatus.open,
  }) => _posts[id] = _PostRow(id, employer, d, created)..status = status;

  void _application(
    String id,
    String student,
    String post,
    DateTime created, {
    String message = '',
    ApplicationStatus status = ApplicationStatus.sent,
    DateTime? decided,
  }) {
    final s = _students[student]!, p = _posts[post]!;
    final km = Geo.km(
      geo.commune(s.communeId)!,
      geo.commune(p.draft.communeId)!,
    );
    _apps[id] =
        _AppRow(id, post, student, message, _score(p.draft, s, km), created)
          ..status = status
          ..viewedAt = status == ApplicationStatus.sent ? null : created
          ..decidedAt = decided;
    if (status == ApplicationStatus.accepted) p.accepted++;
  }

  void _seed() {
    const m = DaySlot.morning, a = DaySlot.afternoon, e = DaySlot.evening;

    _employer(
      FakeSeed.employer,
      '+213661987654',
      const EmployerProfile(
        name: 'Café Ezzahra',
        activity: 'food',
        communeId: FakeSeed.batna,
        address: 'Rue Larbi Ben M’hidi, Batna centre',
        phone: '',
        description: 'Café-restaurant familial au centre-ville de Batna.',
        verified: true,
      ),
    );
    _employer(
      'seed-expo',
      '+213770112233',
      const EmployerProfile(
        name: 'Expo Batna Events',
        activity: 'events',
        communeId: FakeSeed.batna,
        address: 'Salle omnisports, Batna',
        phone: '',
        verified: true,
      ),
    );
    _employer(
      FakeSeed.unverifiedEmployer,
      '+213550445566',
      const EmployerProfile(
        name: 'Famille Haddad',
        activity: 'individual',
        communeId: FakeSeed.batna,
        address: 'Parc à fourrage, Batna',
        phone: '',
      ),
    );
    _employer(
      'seed-assoc',
      '+213661223344',
      const EmployerProfile(
        name: 'Association des étudiants bénévoles de la wilaya de Batna',
        activity: 'association',
        communeId: FakeSeed.batna,
        address: 'Maison de jeunes, Batna',
        phone: '',
        verified: true,
      ),
    );
    _employer(
      'seed-shop',
      '+213772334455',
      const EmployerProfile(
        name: 'Boutique Lina Mode',
        activity: 'shop',
        communeId: FakeSeed.tazoult,
        address: 'Avenue principale, Tazoult',
        phone: '',
      ),
    );

    _student(
      FakeSeed.student,
      '+213661234567',
      StudentProfile(
        fullName: 'Yasmine Belkacem',
        university: 'batna2',
        field: 'cs',
        year: 'm1',
        communeId: FakeSeed.batna,
        phone: '',
        languages: const {'ar', 'fr'},
        bio:
            'Étudiante en informatique, sérieuse et ponctuelle. '
            'Disponible le week-end et en soirée.',
        skills: const ['service', 'cashier', 'excel', 'reception', 'english'],
        workTypes: const {WorkType.partTime},
        availability: _grid({
          5: [m, a],
          6: [m, a],
          1: [e],
          3: [e],
        }),
        onboarded: true,
      ),
    );
    _student(
      'seed-amine',
      '+213770445566',
      StudentProfile(
        fullName: 'Amine Ouali',
        university: 'batna1',
        field: 'management',
        year: 'l3',
        communeId: FakeSeed.fesdis,
        phone: '',
        languages: const {'ar', 'fr', 'en'},
        bio: 'Je travaille vite et j’aime le contact avec les clients.',
        skills: const ['sales', 'cashier', 'social'],
        workTypes: const {WorkType.partTime, WorkType.contract},
        availability: _grid({
          for (var d = 0; d < 7; d++) d: [e],
          5: [a, e],
          6: [a, e],
        }),
        onboarded: true,
      ),
    );
    _student(
      FakeSeed.otherStudent,
      '+213550778899',
      StudentProfile(
        fullName: 'Sara Boudiaf',
        university: 'batna2',
        field: 'english',
        year: 'l2',
        communeId: FakeSeed.batna,
        phone: '',
        languages: const {'ar', 'fr', 'en'},
        skills: const ['english', 'reception', 'animation', 'host'],
        workTypes: const {WorkType.partTime},
        availability: WeekGrid.fromMoments({m}),
        onboarded: true,
      ),
    );
    _student(
      'seed-long',
      '+213661445566',
      StudentProfile(
        fullName: 'Abderrahmane Benmohamed-Belkacemi',
        university: '~Université des sciences islamiques Émir Abdelkader de Constantine',
        field: 'islamic',
        year: 'phd',
        communeId: FakeSeed.ouedChaaba,
        phone: '',
        languages: const {'ar', 'fr', 'en', 'ber'},
        bio:
            'Doctorant, je cherche des missions ponctuelles en semaine '
            'l’après-midi, de préférence dans la logistique.',
        skills: const ['logistics', 'video', '~Gestion de stock informatisée'],
        availability: _grid({
          for (var d = 0; d < 5; d++) d: [a],
        }),
        onboarded: true,
      ),
    );

    final salon = _next(DateTime.thursday);
    _post(
      'p1',
      FakeSeed.employer,
      _ago(hours: 2),
      const PostDraft(
        kind: PostKind.mission,
        title: 'Serveur·se en café',
        category: PostCategory.service,
        paid: true,
        payAmount: 1500,
        payUnit: PayUnit.service,
        schedule: Schedule.recurring(days: 96, start: 480, end: 840),
        communeId: FakeSeed.batna,
        address: 'Rue Larbi Ben M’hidi, Batna centre',
        places: 2,
        skills: ['service', 'cashier'],
        languages: ['ar', 'fr'],
        description:
            'Renfort pour le service du week-end en salle et en terrasse. '
            'Repas offert, équipe de 5 personnes.',
      ),
    );
    _post(
      'p2',
      'seed-shop',
      _ago(days: 1),
      PostDraft(
        kind: PostKind.mission,
        title: 'Caissier·ère, boutique de vêtements',
        category: PostCategory.sales,
        paid: true,
        payAmount: 1800,
        payUnit: PayUnit.day,
        schedule: Schedule.once(
          date: _next(DateTime.saturday),
          start: 600,
          end: 1080,
        ),
        communeId: FakeSeed.tazoult,
        address: 'Avenue principale, Tazoult',
        places: 1,
        skills: const ['cashier', 'sales'],
        languages: const ['ar', 'fr'],
        description:
            'Remplacement pendant les soldes : caisse, emballage et conseil '
            'aux clientes.',
      ),
    );
    _post(
      'p3',
      'seed-expo',
      _ago(hours: 5),
      PostDraft(
        kind: PostKind.mission,
        title: 'Montage de stands, salon de l’étudiant',
        category: PostCategory.events,
        paid: true,
        payAmount: 2000,
        payUnit: PayUnit.day,
        schedule: Schedule.once(
          date: _next(DateTime.wednesday),
          start: 420,
          end: 720,
        ),
        communeId: FakeSeed.batna,
        address: 'Salle omnisports, Batna',
        places: 6,
        skills: const ['logistics'],
        description:
            'Installer les stands et la signalétique la veille du salon. '
            'Travail en équipe, gants fournis.',
      ),
    );
    _post(
      'p4',
      FakeSeed.employer,
      _ago(days: 3),
      const PostDraft(
        kind: PostKind.mission,
        title: 'Plonge en soirée',
        category: PostCategory.service,
        paid: true,
        payAmount: 1200,
        payUnit: PayUnit.service,
        schedule: Schedule.recurring(days: 24, start: 1080, end: 1380),
        communeId: FakeSeed.batna,
        address: 'Rue Larbi Ben M’hidi, Batna centre',
        places: 1,
        skills: ['dishwashing'],
        description:
            'Vaisselle et rangement de la cuisine après le service du soir.',
      ),
    );
    _post(
      'p5',
      'seed-expo',
      _ago(hours: 6),
      PostDraft(
        kind: PostKind.event,
        title: 'Hôtesse d’accueil, salon',
        category: PostCategory.events,
        paid: true,
        payAmount: 2500,
        payUnit: PayUnit.day,
        schedule: Schedule.once(
          date: salon,
          until: DateTime(salon.year, salon.month, salon.day + 2),
          start: 540,
          end: 1020,
        ),
        communeId: FakeSeed.batna,
        address: 'Salle omnisports, Batna',
        places: 4,
        skills: const ['reception', 'host'],
        languages: const ['ar', 'fr', 'en'],
        description:
            'Accueil et orientation des visiteurs au salon de l’étudiant. '
            'Tenue fournie, pause déjeuner incluse.',
      ),
    );
    _post(
      'p6',
      'seed-assoc',
      _ago(days: 1),
      PostDraft(
        kind: PostKind.event,
        title: 'Bénévole, collecte de sang',
        category: PostCategory.events,
        paid: false,
        schedule: Schedule.once(
          date: _next(DateTime.saturday),
          start: 540,
          end: 780,
        ),
        communeId: FakeSeed.batna,
        address: 'Maison de jeunes, Batna',
        places: 10,
        skills: const ['reception'],
        languages: const ['ar', 'fr'],
        description:
            'Accueillir les donneurs et préparer les collations. Attestation '
            'de bénévolat remise à la fin de la journée.',
      ),
    );
    _post(
      'p7',
      'seed-assoc',
      _ago(days: 2),
      PostDraft(
        kind: PostKind.event,
        title:
            'Animateur·rice d’ateliers de robotique et de programmation pour '
            'les enfants du quartier',
        category: PostCategory.tutoring,
        paid: true,
        payAmount: 1500,
        payUnit: PayUnit.service,
        schedule: Schedule.once(
          date: _next(DateTime.sunday),
          start: 840,
          end: 1020,
        ),
        communeId: FakeSeed.ouedChaaba,
        address: 'École primaire Ibn Khaldoun, Oued Chaaba',
        places: 3,
        skills: const ['animation', 'excel'],
        description:
            'Encadrer des groupes de huit enfants pendant un atelier de '
            'découverte : petits robots, jeux de logique et premiers pas en '
            'programmation. Le matériel et le déroulé sont fournis.',
      ),
    );
    _post(
      'p8',
      FakeSeed.unverifiedEmployer,
      _ago(hours: 4),
      const PostDraft(
        kind: PostKind.job,
        title: 'Cours de maths, 3AS',
        category: PostCategory.tutoring,
        paid: true,
        payAmount: 1200,
        payUnit: PayUnit.hour,
        schedule: Schedule.recurring(days: 10, start: 1080, end: 1200),
        communeId: FakeSeed.batna,
        address: 'Parc à fourrage, Batna',
        places: 1,
        skills: ['math'],
        languages: ['ar', 'fr'],
        description:
            'Soutien en mathématiques pour un élève de terminale, à domicile. '
            'Objectif : préparer le bac.',
      ),
    );
    _post(
      'p9',
      FakeSeed.employer,
      _ago(days: 20),
      const PostDraft(
        kind: PostKind.job,
        title: 'Barista du matin',
        category: PostCategory.service,
        paid: true,
        payAmount: 1300,
        payUnit: PayUnit.service,
        schedule: Schedule.recurring(days: 79, start: 420, end: 600),
        communeId: FakeSeed.batna,
        address: 'Rue Larbi Ben M’hidi, Batna centre',
        places: 1,
        skills: ['barista'],
        description: 'Préparer les cafés et servir le comptoir le matin.',
      ),
      status: PostStatus.closed,
    );
    _post(
      'p11',
      FakeSeed.employer,
      _ago(days: 6),
      PostDraft(
        kind: PostKind.mission,
        title: 'Renfort cuisine, soirée privée',
        category: PostCategory.service,
        paid: true,
        payAmount: 2000,
        payUnit: PayUnit.service,
        schedule: Schedule.once(
          date: _next(DateTime.saturday),
          start: 1080,
          end: 1380,
        ),
        communeId: FakeSeed.batna,
        address: 'Rue Larbi Ben M’hidi, Batna centre',
        places: 1,
        skills: const ['dishwashing', 'service'],
        description:
            'Aider en cuisine et au service pour un dîner de fiançailles '
            '(40 invités).',
      ),
      status: PostStatus.filled,
    );
    _post(
      'p10',
      'seed-shop',
      _ago(days: 2),
      const PostDraft(
        kind: PostKind.job,
        title: 'Vendeur·se à temps partiel',
        category: PostCategory.sales,
        paid: true,
        payAmount: 25000,
        payUnit: PayUnit.month,
        schedule: Schedule.recurring(days: 79, start: 1020, end: 1260),
        communeId: FakeSeed.tazoult,
        address: 'Avenue principale, Tazoult',
        places: 1,
        skills: ['sales', 'social'],
        description:
            'Conseil clientèle et mise en rayon en fin de journée. '
            'Contrat de 3 mois renouvelable.',
      ),
    );

    // Over: a past mission Yasmine worked (B10 « Passées »).
    _post(
      'p12',
      'seed-shop',
      _ago(days: 9),
      PostDraft(
        kind: PostKind.mission,
        title: 'Inventaire de fin de mois',
        category: PostCategory.sales,
        paid: true,
        payAmount: 1500,
        payUnit: PayUnit.service,
        schedule: Schedule.once(date: _day(-3), start: 540, end: 780),
        communeId: FakeSeed.tazoult,
        address: 'Avenue principale, Tazoult',
        places: 1,
        skills: const ['sales'],
        description: 'Compter le stock et ranger la réserve.',
      ),
      status: PostStatus.filled,
    );

    _application(
      'a1',
      FakeSeed.otherStudent,
      'p1',
      _ago(hours: 3),
      message:
          'Bonjour, j’ai déjà travaillé en salle l’été dernier. Je suis '
          'disponible tous les week-ends.',
    );
    _application(
      'a2',
      'seed-amine',
      'p1',
      _ago(days: 1),
      message: 'Disponible le samedi et le dimanche après-midi.',
      status: ApplicationStatus.viewed,
    );
    _application('a3', 'seed-long', 'p4', _ago(minutes: 30));
    _application(
      'a4',
      FakeSeed.student,
      'p5',
      _ago(days: 2),
      message: 'Bonjour, je suis à l’aise avec l’accueil du public.',
      status: ApplicationStatus.accepted,
      decided: _ago(days: 1),
    );
    _application(
      'a5',
      FakeSeed.student,
      'p3',
      _ago(days: 1),
      status: ApplicationStatus.viewed,
    );
    _application(
      'a7',
      'seed-amine',
      'p11',
      _ago(days: 5),
      message: 'J’ai déjà travaillé en cuisine pour des mariages.',
      status: ApplicationStatus.accepted,
      decided: _ago(days: 4),
    );
    _application(
      'a6',
      FakeSeed.student,
      'p10',
      _ago(days: 4),
      status: ApplicationStatus.declined,
      decided: _ago(days: 2),
    );
    _application('a8', FakeSeed.student, 'p8', _ago(hours: 2));
    _application(
      'a9',
      FakeSeed.student,
      'p12',
      _ago(days: 8),
      status: ApplicationStatus.accepted,
      decided: _ago(days: 7),
    );
  }
}

/// Communes of the nationwide sample data (`assets/data/communes.json`).
abstract final class FakeNation {
  static const algerCentre = 556;
  static const hydra = 589;
  static const babEzzouar = 558;
  static const kouba = 591;
  static const cheraga = 573;
  static const oran = 1131;
  static const birElDjir = 1116;
  static const esSenia = 1123;
  static const constantine = 891;
  static const elKhroub = 893;
  static const annaba = 842;
  static const elBouni = 846;
  static const setif = 729;
  static const elEulma = 706;
  static const tlemcen = 443;
  static const mansourah = 424;
  static const bejaia = 187;
  static const blida = 288;
  static const boufarik = 290;
  static const tiziOuzou = 549;
  static const biskra = 233;
  static const ouargla = 1101;
}

extension on FakeBackend {
  /// Employers, posts and students in other wilayas, so « Pour toi » (30 km)
  /// and C8 find something wherever the account is set up. Only the app run
  /// without `env/dev.json` adds them (`nationwide: true`).
  void _seedNationwide() {
    const m = DaySlot.morning, a = DaySlot.afternoon, e = DaySlot.evening;
    var phone = 550100000;
    String nextPhone() => '+213${phone++}';

    void biz(
      String id,
      String name,
      String activity,
      int commune,
      String address, {
      String description = '',
      bool verified = false,
    }) => _employer(
      id,
      nextPhone(),
      EmployerProfile(
        name: name,
        activity: activity,
        communeId: commune,
        address: address,
        phone: '',
        description: description,
        verified: verified,
      ),
    );

    var postSeq = 0;
    void job(
      String employer,
      String title,
      PostKind kind,
      PostCategory category,
      Schedule schedule, {
      int? pay,
      PayUnit? unit,
      int places = 1,
      List<String> skills = const [],
      List<String> languages = const ['ar', 'fr'],
      String description = '',
      int hoursAgo = 6,
    }) {
      final e = _employers[employer]!;
      _post(
        'n${++postSeq}',
        employer,
        _ago(hours: hoursAgo + postSeq),
        PostDraft(
          kind: kind,
          title: title,
          category: category,
          paid: pay != null,
          payAmount: pay,
          payUnit: pay == null ? null : unit,
          schedule: schedule,
          communeId: e.communeId,
          address: e.address,
          places: places,
          skills: skills,
          languages: languages,
          description: description,
        ),
      );
    }

    WeekGrid grid(Map<int, List<DaySlot>> cells) {
      var g = const WeekGrid();
      cells.forEach((day, slots) {
        for (final s in slots) {
          if (!g.has(day, s)) g = g.toggle(day, s);
        }
      });
      return g;
    }

    var studentSeq = 0;
    void student(
      String fullName,
      String university,
      String field,
      String year,
      int commune,
      List<String> skills,
      Map<int, List<DaySlot>> free,
    ) => _student(
      'seed-nat-${++studentSeq}',
      nextPhone(),
      StudentProfile(
        fullName: fullName,
        university: university,
        field: field,
        year: year,
        communeId: commune,
        phone: '',
        languages: const {'ar', 'fr'},
        skills: skills,
        workTypes: const {WorkType.partTime},
        availability: grid(free),
        onboarded: true,
      ),
    );

    // Recurring days: bit 0 = Monday … bit 6 = Sunday.
    const weekend = 96, tueThu = 10, monWedSat = 37, wed = 4, sat = 32;
    const sun = 64, weekdays = 31;

    // ── Alger ──────────────────────────────────────────────────────────
    biz(
      'seed-alg-cafe',
      'Café Les Arcades',
      'food',
      FakeNation.algerCentre,
      'Rue Didouche Mourad, Alger-Centre',
      description: 'Café-pâtisserie au cœur d’Alger.',
      verified: true,
    );
    biz(
      'seed-alg-lib',
      'Librairie du Savoir',
      'shop',
      FakeNation.hydra,
      'Rue des Frères Ouaddek, Hydra',
    );
    biz(
      'seed-alg-cours',
      'Centre Réussite',
      'other',
      FakeNation.kouba,
      'Avenue de l’Indépendance, Kouba',
    );
    biz(
      'seed-alg-assoc',
      'Association Nour',
      'association',
      FakeNation.babEzzouar,
      'Cité universitaire, Bab Ezzouar',
      verified: true,
    );
    biz(
      'seed-alg-resto',
      'Pizzeria Chéraga',
      'food',
      FakeNation.cheraga,
      'Boulevard central, Chéraga',
    );
    job(
      'seed-alg-cafe',
      'Serveur·se le week-end',
      PostKind.mission,
      PostCategory.service,
      const Schedule.recurring(days: weekend, start: 480, end: 840),
      pay: 1800,
      unit: PayUnit.day,
      places: 2,
      skills: const ['service', 'cashier'],
      description: 'Service en salle le samedi et le dimanche matin.',
    );
    job(
      'seed-alg-cafe',
      'Barista du soir',
      PostKind.job,
      PostCategory.service,
      const Schedule.recurring(days: tueThu, start: 1020, end: 1260),
      pay: 300,
      unit: PayUnit.hour,
      skills: const ['barista', 'service'],
    );
    job(
      'seed-alg-lib',
      'Vendeur·se en librairie',
      PostKind.job,
      PostCategory.sales,
      const Schedule.recurring(days: monWedSat, start: 840, end: 1080),
      pay: 25000,
      unit: PayUnit.month,
      skills: const ['sales', 'cashier'],
    );
    job(
      'seed-alg-cours',
      'Soutien en maths au lycée',
      PostKind.job,
      PostCategory.tutoring,
      const Schedule.recurring(days: tueThu, start: 1080, end: 1200),
      pay: 800,
      unit: PayUnit.hour,
      places: 2,
      skills: const ['math', 'tutoring'],
    );
    job(
      'seed-alg-assoc',
      'Collecte alimentaire solidaire',
      PostKind.event,
      PostCategory.events,
      Schedule.once(date: _next(DateTime.saturday), start: 540, end: 780),
      places: 10,
      skills: const ['logistics', 'reception'],
      description: 'Accueillir les donateurs et trier les dons.',
    );
    job(
      'seed-alg-resto',
      'Livreur·se à vélo le soir',
      PostKind.job,
      PostCategory.service,
      const Schedule.recurring(days: weekdays, start: 1080, end: 1320),
      pay: 1500,
      unit: PayUnit.day,
      skills: const ['logistics'],
    );
    student(
      'Lina Bensalem',
      'alger3',
      'economics',
      'l3',
      FakeNation.hydra,
      const ['sales', 'cashier', 'service'],
      {
        5: [m],
        6: [m],
      },
    );
    student(
      'Omar Mansouri',
      'alger1',
      'civil',
      'm1',
      FakeNation.kouba,
      const ['math', 'tutoring', 'excel'],
      {
        1: [e],
        3: [e],
        5: [m],
        6: [m],
      },
    );
    student(
      'Ines Zerrouki',
      'alger2',
      'english',
      'l2',
      FakeNation.babEzzouar,
      const ['english', 'reception', 'host'],
      {
        5: [m, a],
        6: [m, a],
      },
    );
    student(
      'Hichem Aït Ali',
      'alger1',
      'cs',
      'l3',
      FakeNation.algerCentre,
      const ['tech', 'service', 'barista'],
      {
        for (var d = 0; d < 5; d++) d: [e],
        5: [m],
        6: [m],
      },
    );

    // ── Oran ───────────────────────────────────────────────────────────
    biz(
      'seed-ora-cafe',
      'Café du Front de Mer',
      'food',
      FakeNation.oran,
      'Boulevard de l’ALN, Oran',
      verified: true,
    );
    biz(
      'seed-ora-shop',
      'Galerie Bir El Djir',
      'shop',
      FakeNation.birElDjir,
      'Centre commercial, Bir El Djir',
    );
    biz(
      'seed-ora-events',
      'Oran Events',
      'events',
      FakeNation.esSenia,
      'Route de l’aéroport, Es Sénia',
      verified: true,
    );
    job(
      'seed-ora-cafe',
      'Serveur·se en terrasse',
      PostKind.mission,
      PostCategory.service,
      const Schedule.recurring(days: weekend, start: 600, end: 960),
      pay: 2000,
      unit: PayUnit.day,
      places: 2,
      skills: const ['service'],
    );
    job(
      'seed-ora-shop',
      'Vendeur·se en boutique',
      PostKind.job,
      PostCategory.sales,
      const Schedule.recurring(days: monWedSat, start: 780, end: 1080),
      pay: 24000,
      unit: PayUnit.month,
      skills: const ['sales', 'social'],
    );
    job(
      'seed-ora-events',
      'Hôte·sse au salon de l’auto',
      PostKind.event,
      PostCategory.events,
      Schedule.once(date: _next(DateTime.friday), start: 540, end: 1020),
      pay: 2500,
      unit: PayUnit.day,
      places: 6,
      skills: const ['host', 'reception'],
      languages: const ['ar', 'fr', 'en'],
    );
    student(
      'Yacine Benali',
      'usto',
      'electrical',
      'm1',
      FakeNation.oran,
      const ['service', 'host'],
      {
        5: [m, a],
        6: [m, a],
      },
    );
    student(
      'Nesrine Hamidi',
      'oran1',
      'commerce',
      'l2',
      FakeNation.birElDjir,
      const ['sales', 'cashier', 'social'],
      {
        0: [a],
        2: [a],
        5: [a],
      },
    );
    student(
      'Karima Toumi',
      'oran2',
      'english',
      'l3',
      FakeNation.esSenia,
      const ['english', 'reception', 'host'],
      {
        4: [m, a],
        5: [m],
      },
    );

    // ── Constantine ────────────────────────────────────────────────────
    biz(
      'seed-cst-lib',
      'Librairie Cirta',
      'shop',
      FakeNation.constantine,
      'Rue Abane Ramdane, Constantine',
    );
    biz(
      'seed-cst-cours',
      'École Ibn Badis',
      'other',
      FakeNation.elKhroub,
      'Cité 1 600 logements, El Khroub',
    );
    job(
      'seed-cst-lib',
      'Inventaire de la rentrée',
      PostKind.mission,
      PostCategory.sales,
      Schedule.once(date: _day(9), start: 540, end: 1020),
      pay: 2200,
      unit: PayUnit.day,
      places: 3,
      skills: const ['logistics', 'excel'],
    );
    job(
      'seed-cst-cours',
      'Cours de physique au collège',
      PostKind.job,
      PostCategory.tutoring,
      const Schedule.recurring(days: sat, start: 540, end: 720),
      pay: 700,
      unit: PayUnit.hour,
      skills: const ['physics', 'tutoring'],
    );
    student(
      'Amel Boukhalfa',
      'constantine1',
      'physics',
      'm1',
      FakeNation.constantine,
      const ['physics', 'math', 'tutoring'],
      {
        5: [m, a],
        3: [e],
      },
    );
    student(
      'Riad Kerboua',
      'constantine2',
      'management',
      'l3',
      FakeNation.elKhroub,
      const ['logistics', 'excel', 'sales'],
      {
        for (var d = 0; d < 7; d++) d: [m],
      },
    );

    // ── Annaba ─────────────────────────────────────────────────────────
    biz(
      'seed-ann-hotel',
      'Hôtel Seybouse',
      'food',
      FakeNation.annaba,
      'Cours de la Révolution, Annaba',
      verified: true,
    );
    biz(
      'seed-ann-assoc',
      'Association Bouna Verte',
      'association',
      FakeNation.elBouni,
      'Maison de jeunes, El Bouni',
      verified: true,
    );
    job(
      'seed-ann-hotel',
      'Réceptionniste le week-end',
      PostKind.job,
      PostCategory.service,
      const Schedule.recurring(days: weekend, start: 840, end: 1320),
      pay: 30000,
      unit: PayUnit.month,
      skills: const ['reception', 'english'],
      languages: const ['ar', 'fr', 'en'],
    );
    job(
      'seed-ann-assoc',
      'Nettoyage de la plage',
      PostKind.event,
      PostCategory.events,
      Schedule.once(date: _next(DateTime.saturday), start: 480, end: 720),
      places: 15,
      skills: const ['logistics'],
    );
    student(
      'Sofiane Djebbar',
      'annaba',
      'tourism',
      'l2',
      FakeNation.annaba,
      const ['reception', 'english', 'service'],
      {
        5: [a, e],
        6: [a, e],
      },
    );
    student(
      'Meriem Ghanem',
      'annaba',
      'biology',
      'l1',
      FakeNation.elBouni,
      const ['animation', 'logistics'],
      {
        5: [m],
        6: [m],
      },
    );

    // ── Sétif ──────────────────────────────────────────────────────────
    biz(
      'seed-stf-resto',
      'Restaurant Ain El Fouara',
      'food',
      FakeNation.setif,
      'Avenue du 8 Mai 1945, Sétif',
    );
    biz(
      'seed-stf-shop',
      'Marché El Eulma Mode',
      'shop',
      FakeNation.elEulma,
      'Souk Dubaï, El Eulma',
    );
    job(
      'seed-stf-resto',
      'Plonge le vendredi midi',
      PostKind.mission,
      PostCategory.service,
      const Schedule.recurring(days: 16, start: 660, end: 960),
      pay: 1500,
      unit: PayUnit.day,
      skills: const ['dishwashing'],
    );
    job(
      'seed-stf-shop',
      'Caissier·ère le samedi',
      PostKind.job,
      PostCategory.sales,
      const Schedule.recurring(days: sat, start: 540, end: 1080),
      pay: 1800,
      unit: PayUnit.day,
      skills: const ['cashier', 'sales'],
    );
    student(
      'Walid Saadi',
      'setif1',
      'finance',
      'l3',
      FakeNation.setif,
      const ['cashier', 'excel', 'dishwashing'],
      {
        4: [m, a],
        5: [m, a],
      },
    );

    // ── Tlemcen ────────────────────────────────────────────────────────
    biz(
      'seed-tlm-cafe',
      'Salon de thé El Mechouar',
      'food',
      FakeNation.tlemcen,
      'Place de l’Émir Abdelkader, Tlemcen',
    );
    job(
      'seed-tlm-cafe',
      'Serveur·se l’après-midi',
      PostKind.job,
      PostCategory.service,
      const Schedule.recurring(days: monWedSat, start: 840, end: 1080),
      pay: 250,
      unit: PayUnit.hour,
      skills: const ['service', 'barista'],
    );
    student(
      'Asma Benyoucef',
      'tlemcen',
      'arabic',
      'm1',
      FakeNation.mansourah,
      const ['service', 'barista'],
      {
        0: [a],
        2: [a],
        5: [a],
      },
    );

    // ── Béjaïa, Tizi Ouzou, Blida ──────────────────────────────────────
    biz(
      'seed-bja-hotel',
      'Auberge des Aiguades',
      'food',
      FakeNation.bejaia,
      'Route des Aiguades, Béjaïa',
    );
    job(
      'seed-bja-hotel',
      'Animateur·rice pour enfants',
      PostKind.mission,
      PostCategory.events,
      const Schedule.recurring(days: weekend, start: 600, end: 1020),
      pay: 2000,
      unit: PayUnit.day,
      skills: const ['animation'],
      languages: const ['ar', 'fr', 'ber'],
    );
    biz(
      'seed-tzo-cours',
      'Centre Lalla Fadhma',
      'other',
      FakeNation.tiziOuzou,
      'Nouvelle ville, Tizi Ouzou',
    );
    job(
      'seed-tzo-cours',
      'Cours d’anglais pour lycéens',
      PostKind.job,
      PostCategory.tutoring,
      const Schedule.recurring(days: tueThu, start: 1020, end: 1140),
      pay: 750,
      unit: PayUnit.hour,
      skills: const ['english', 'tutoring'],
      languages: const ['fr', 'en', 'ber'],
    );
    biz(
      'seed-bld-shop',
      'Pépinière de la Mitidja',
      'shop',
      FakeNation.boufarik,
      'Route nationale 1, Boufarik',
    );
    job(
      'seed-bld-shop',
      'Vente de plantes le week-end',
      PostKind.mission,
      PostCategory.sales,
      const Schedule.recurring(days: weekend, start: 480, end: 780),
      pay: 1600,
      unit: PayUnit.day,
      skills: const ['sales'],
    );
    student(
      'Kahina Ait Said',
      'tizi',
      'english',
      'l3',
      FakeNation.tiziOuzou,
      const ['english', 'tutoring'],
      {
        1: [e],
        3: [e],
      },
    );
    student(
      'Rayan Bouzid',
      'blida1',
      'agronomy',
      'l2',
      FakeNation.blida,
      const ['sales', 'logistics'],
      {
        5: [m],
        6: [m],
      },
    );
    student(
      'Thiziri Mebarki',
      'bejaia',
      'arts',
      'l1',
      FakeNation.bejaia,
      const ['animation', 'social'],
      {
        5: [m, a],
        6: [m, a],
      },
    );

    // ── Sud: Biskra, Ouargla ───────────────────────────────────────────
    biz(
      'seed-bsk-dattes',
      'Coopérative des Dattes',
      'other',
      FakeNation.biskra,
      'Zone d’activités, Biskra',
    );
    job(
      'seed-bsk-dattes',
      'Tri des dattes (récolte)',
      PostKind.mission,
      PostCategory.other,
      const Schedule.recurring(days: sun, start: 420, end: 720),
      pay: 1700,
      unit: PayUnit.day,
      places: 5,
      skills: const ['logistics'],
    );
    biz(
      'seed-oua-tech',
      'Ouargla Informatique',
      'shop',
      FakeNation.ouargla,
      'Rue du 1er Novembre, Ouargla',
    );
    job(
      'seed-oua-tech',
      'Assistant·e en réparation de téléphones',
      PostKind.job,
      PostCategory.other,
      const Schedule.recurring(days: wed, start: 840, end: 1080),
      pay: 1200,
      unit: PayUnit.day,
      skills: const ['tech'],
    );
    student(
      'Abdelkader Messaoudi',
      'biskra',
      'agronomy',
      'l3',
      FakeNation.biskra,
      const ['logistics'],
      {
        6: [m],
      },
    );
    student(
      'Imane Kaci',
      'ouargla',
      'cs',
      'm1',
      FakeNation.ouargla,
      const ['tech', 'excel'],
      {
        2: [a],
        5: [a],
      },
    );
  }
}
