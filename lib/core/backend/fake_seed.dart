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
