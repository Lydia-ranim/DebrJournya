// Seed data, ported from the former supabase/seed/*.sql (same ids, same
// people, same posts). Fake people and fake phones. Communes are ids from
// assets/data/communes.json (556 Alger-Centre, 558 Bab Ezzouar, 589 Hydra,
// 591 Kouba…).
//
// Availability: bit = day × 4 + slot (day 0 = Monday; slots 0 matin,
// 1 après-midi, 2 soir, 3 nuit). Post days: bit 0 = Monday … bit 6 = Sunday.
// Single-date posts are dated in days from the day the seed runs.

export type Kind = 'demo' | 'qa';

export interface Account {
  id: string;
  email: string;
  role: 'student' | 'employer';
  phone: string | null;
}

export interface Employer {
  id: string;
  name: string;
  activity: string;
  commune_id: number;
  address: string;
  description: string;
  verified: boolean;
}

export interface Student {
  id: string;
  full_name: string;
  university: string;
  field_of_study: string;
  study_year: string;
  commune_id: number;
  languages: string[];
  bio: string;
  skills: string[];
  work_types: string[];
  availability: number;
}

export interface Post {
  id: string;
  employer_id: string;
  kind: 'job' | 'mission' | 'event';
  title: string;
  category: string;
  paid: boolean;
  pay_amount: number | null;
  pay_unit: string | null;
  /** Recurring when null; else days from today (start, end or null). */
  once: [number, number | null] | null;
  days: number;
  start_time: string;
  end_time: string;
  commune_id: number;
  address: string;
  places: number;
  skills: string[];
  languages: string[];
  description: string;
}

/** An application made as the student, then moved as the employer. */
export interface Application {
  post_id: string;
  student_id: string;
  message: string;
  cv_language: 'fr' | 'ar' | null;
  then?: 'viewed' | 'accepted' | 'declined';
}

const D = (n: number) => `de300000-0000-4000-8000-${String(n).padStart(12, '0')}`;
const Q = (n: number) => `9a000000-0000-4000-8000-${String(n).padStart(12, '0')}`;

const recurring = (
  id: string, employer_id: string, kind: Post['kind'], title: string, category: string,
  pay: [number, string] | null, days: number, start_time: string, end_time: string,
  commune_id: number, address: string, places: number, skills: string[], languages: string[],
  description: string,
): Post => ({
  id, employer_id, kind, title, category, paid: pay != null, pay_amount: pay?.[0] ?? null,
  pay_unit: pay?.[1] ?? null, once: null, days, start_time, end_time, commune_id, address,
  places, skills, languages, description,
});

const once = (
  id: string, employer_id: string, kind: Post['kind'], title: string, category: string,
  pay: [number, string] | null, from: number, to: number | null, start_time: string,
  end_time: string, commune_id: number, address: string, places: number, skills: string[],
  languages: string[], description: string,
): Post => ({
  ...recurring(id, employer_id, kind, title, category, pay, 0, start_time, end_time, commune_id,
    address, places, skills, languages, description),
  once: [from, to],
});

// ── Demo (cannot sign in: no password, disabled, address in .invalid) ──────

const demoEmployers: Array<[number, string, string, Employer]> = [
  [1, 'demo.cafe', '+213550000101', { id: D(1), name: 'Café Les Arcades', activity: 'food', commune_id: 556, address: 'Rue Didouche Mourad, Alger-Centre', description: 'Café-pâtisserie au cœur d’Alger, équipe jeune et horaires adaptés aux étudiants.', verified: false }],
  [2, 'demo.librairie', '+213550000102', { id: D(2), name: 'Librairie du Savoir', activity: 'shop', commune_id: 589, address: 'Rue des Frères Ouaddek, Hydra', description: 'Librairie et papeterie, rayons scolaires et universitaires.', verified: false }],
  [3, 'demo.cours', '+213550000103', { id: D(3), name: 'Centre Réussite', activity: 'other', commune_id: 591, address: 'Avenue de l’Indépendance, Kouba', description: 'Centre de soutien scolaire du collège au lycée.', verified: false }],
  // Verified (by the team): it may post unpaid events (CLAUDE.md §3).
  [4, 'demo.association', '+213550000104', { id: D(4), name: 'Association Nour', activity: 'association', commune_id: 558, address: 'Cité universitaire, Bab Ezzouar', description: 'Association étudiante : collectes, ateliers pour enfants, salons.', verified: true }],
  [1001, 'demo.oran.cafe', '+213550001001', { id: D(1001), name: 'Café du Front de Mer', activity: 'food', commune_id: 1131, address: 'Boulevard de l’ALN, Oran', description: 'Café face à la mer, équipe jeune.', verified: false }],
  [1002, 'demo.oran.events', '+213550001002', { id: D(1002), name: 'Oran Events', activity: 'events', commune_id: 1123, address: 'Route de l’aéroport, Es Sénia', description: 'Salons, foires et événements d’entreprise.', verified: true }],
  [1003, 'demo.constantine', '+213550001003', { id: D(1003), name: 'Librairie Cirta', activity: 'shop', commune_id: 891, address: 'Rue Abane Ramdane, Constantine', description: 'Librairie et papeterie.', verified: false }],
  [1004, 'demo.annaba', '+213550001004', { id: D(1004), name: 'Association Bouna Verte', activity: 'association', commune_id: 846, address: 'Maison de jeunes, El Bouni', description: 'Actions pour l’environnement à Annaba.', verified: true }],
  [1005, 'demo.setif', '+213550001005', { id: D(1005), name: 'Restaurant Ain El Fouara', activity: 'food', commune_id: 729, address: 'Avenue du 8 Mai 1945, Sétif', description: 'Cuisine traditionnelle au centre de Sétif.', verified: false }],
  [1006, 'demo.tlemcen', '+213550001006', { id: D(1006), name: 'Salon de thé El Mechouar', activity: 'food', commune_id: 443, address: 'Place de l’Émir Abdelkader, Tlemcen', description: '', verified: false }],
  [1007, 'demo.bejaia', '+213550001007', { id: D(1007), name: 'Auberge des Aiguades', activity: 'food', commune_id: 187, address: 'Route des Aiguades, Béjaïa', description: '', verified: false }],
  [1008, 'demo.tizi', '+213550001008', { id: D(1008), name: 'Centre Lalla Fadhma', activity: 'other', commune_id: 549, address: 'Nouvelle ville, Tizi Ouzou', description: 'Soutien scolaire et langues.', verified: false }],
  [1009, 'demo.blida', '+213550001009', { id: D(1009), name: 'Pépinière de la Mitidja', activity: 'shop', commune_id: 290, address: 'Route nationale 1, Boufarik', description: '', verified: false }],
  [1010, 'demo.biskra', '+213550001010', { id: D(1010), name: 'Coopérative des Dattes', activity: 'other', commune_id: 233, address: 'Zone d’activités, Biskra', description: '', verified: false }],
  [1011, 'demo.ouargla', '+213550001011', { id: D(1011), name: 'Ouargla Informatique', activity: 'shop', commune_id: 1101, address: 'Rue du 1er Novembre, Ouargla', description: '', verified: false }],
];

const SAT_SUN_MORNINGS = 17825792; // 2^20 + 2^24
const SAT_SUN_DAYS = 53477376; // Sat + Sun mornings and afternoons

const demoStudents: Array<[number, string, string, Omit<Student, 'id' | 'bio'>]> = [
  [2001, 'demo.etu.hydra', '+213660002001', { full_name: 'Lina Bensalem', university: 'alger3', field_of_study: 'economics', study_year: 'l3', commune_id: 589, languages: ['ar', 'fr'], skills: ['sales', 'cashier', 'service'], work_types: ['part_time'], availability: SAT_SUN_MORNINGS }],
  // Tue + Thu evenings + Sat/Sun mornings.
  [2002, 'demo.etu.kouba', '+213660002002', { full_name: 'Omar Mansouri', university: 'alger1', field_of_study: 'civil', study_year: 'm1', commune_id: 591, languages: ['ar', 'fr'], skills: ['math', 'tutoring', 'excel'], work_types: ['part_time'], availability: 17842240 }],
  [2003, 'demo.etu.babezzouar', '+213660002003', { full_name: 'Ines Zerrouki', university: 'alger2', field_of_study: 'english', study_year: 'l2', commune_id: 558, languages: ['ar', 'fr', 'en'], skills: ['english', 'reception', 'host'], work_types: ['part_time'], availability: SAT_SUN_DAYS }],
  [2004, 'demo.etu.oran', '+213660002004', { full_name: 'Yacine Benali', university: 'usto', field_of_study: 'electrical', study_year: 'm1', commune_id: 1131, languages: ['ar', 'fr'], skills: ['service', 'host'], work_types: ['part_time'], availability: SAT_SUN_DAYS }],
  // Sat morning + afternoon, Thu evening.
  [2005, 'demo.etu.constantine', '+213660002005', { full_name: 'Amel Boukhalfa', university: 'constantine1', field_of_study: 'physics', study_year: 'm1', commune_id: 891, languages: ['ar', 'fr'], skills: ['physics', 'math', 'tutoring'], work_types: ['part_time'], availability: 3162112 }],
  [2006, 'demo.etu.annaba', '+213660002006', { full_name: 'Sofiane Djebbar', university: 'annaba', field_of_study: 'tourism', study_year: 'l2', commune_id: 842, languages: ['ar', 'fr', 'en'], skills: ['reception', 'english', 'service'], work_types: ['part_time'], availability: SAT_SUN_DAYS }],
  [2007, 'demo.etu.setif', '+213660002007', { full_name: 'Walid Saadi', university: 'setif1', field_of_study: 'finance', study_year: 'l3', commune_id: 729, languages: ['ar', 'fr'], skills: ['cashier', 'excel', 'dishwashing'], work_types: ['part_time'], availability: SAT_SUN_DAYS }],
  [2008, 'demo.etu.tizi', '+213660002008', { full_name: 'Kahina Ait Said', university: 'tizi', field_of_study: 'english', study_year: 'l3', commune_id: 549, languages: ['ar', 'fr', 'ber'], skills: ['english', 'tutoring'], work_types: ['part_time'], availability: 16448 }],
  [2009, 'demo.etu.blida', '+213660002009', { full_name: 'Rayan Bouzid', university: 'blida1', field_of_study: 'agronomy', study_year: 'l2', commune_id: 288, languages: ['ar', 'fr'], skills: ['sales', 'logistics'], work_types: ['part_time'], availability: SAT_SUN_MORNINGS }],
  [2010, 'demo.etu.batna', '+213660002010', { full_name: 'Sara Boudiaf', university: 'batna2', field_of_study: 'management', study_year: 'l3', commune_id: 123, languages: ['ar', 'fr'], skills: ['service', 'cashier', 'reception'], work_types: ['part_time'], availability: SAT_SUN_DAYS }],
];

const AC = 'Rue Didouche Mourad, Alger-Centre';
const HY = 'Rue des Frères Ouaddek, Hydra';
const KO = 'Avenue de l’Indépendance, Kouba';
const BE = 'Cité universitaire, Bab Ezzouar';

const demoPosts: Post[] = [
  // Café Les Arcades
  recurring(D(101), D(1), 'mission', 'Serveur·se le week-end', 'service', [1800, 'day'], 96, '08:00', '14:00', 556, AC, 2, ['service', 'cashier'], ['ar', 'fr'], 'Service en salle le samedi et le dimanche matin. Débutants bienvenus, on te forme sur place.'),
  recurring(D(102), D(1), 'job', 'Barista du soir', 'service', [300, 'hour'], 10, '17:00', '21:00', 556, AC, 1, ['barista', 'service'], ['ar', 'fr'], 'Préparer les boissons chaudes le mardi et le jeudi soir. Idéal après les cours.'),
  recurring(D(103), D(1), 'mission', 'Plonge le dimanche midi', 'service', [1500, 'day'], 64, '11:00', '16:00', 556, AC, 1, ['dishwashing'], ['ar'], 'Aide en cuisine et plonge pendant le service du dimanche.'),
  // Librairie du Savoir
  recurring(D(201), D(2), 'job', 'Vendeur·se en librairie', 'sales', [25000, 'month'], 37, '14:00', '18:00', 589, HY, 1, ['sales', 'cashier'], ['ar', 'fr'], 'Conseil aux clients et caisse, lundi, mercredi et samedi après-midi.'),
  once(D(202), D(2), 'mission', 'Inventaire de fin d’année', 'sales', [2500, 'day'], 10, 11, '09:00', '17:00', 589, HY, 3, ['logistics', 'excel'], ['fr'], 'Compter et saisir le stock sur deux jours. Repas offert.'),
  // Centre Réussite
  recurring(D(301), D(3), 'job', 'Soutien en maths au lycée', 'tutoring', [800, 'hour'], 10, '18:00', '20:00', 591, KO, 2, ['math', 'tutoring'], ['ar', 'fr'], 'Petits groupes de terminale, mardi et jeudi soir. Programme fourni.'),
  recurring(D(302), D(3), 'job', 'Cours d’anglais pour collégiens', 'tutoring', [700, 'hour'], 32, '10:00', '12:00', 591, KO, 1, ['english'], ['ar', 'fr', 'en'], 'Un groupe de huit élèves le samedi matin, niveau débutant.'),
  recurring(D(303), D(3), 'mission', 'Vidéos courtes pour le centre', 'other', [2000, 'service'], 4, '14:00', '17:00', 591, KO, 1, ['video', 'social'], ['ar', 'fr'], 'Filmer et monter de courtes vidéos de présentation le mercredi après-midi.'),
  // Association Nour (verified)
  once(D(401), D(4), 'event', 'Collecte alimentaire solidaire', 'events', null, 5, null, '09:00', '13:00', 558, BE, 10, ['logistics', 'reception'], ['ar', 'fr'], 'Accueillir les donateurs et trier les dons devant le supermarché. Attestation de bénévolat.'),
  once(D(402), D(4), 'event', 'Accueil au salon de l’étudiant', 'events', [2000, 'day'], 14, 15, '09:00', '17:00', 558, BE, 6, ['reception', 'host'], ['ar', 'fr', 'en'], 'Orienter les visiteurs et distribuer les programmes pendant les deux jours du salon.'),
  once(D(403), D(4), 'event', 'Atelier dessin pour enfants', 'events', null, 8, null, '14:00', '17:00', 558, BE, 4, ['animation'], ['ar'], 'Animer un atelier de dessin pour les enfants du quartier. Matériel fourni.'),
  // Other wilayas
  recurring(D(3001), D(1001), 'mission', 'Serveur·se en terrasse', 'service', [2000, 'day'], 96, '10:00', '16:00', 1131, 'Boulevard de l’ALN, Oran', 2, ['service'], ['ar', 'fr'], 'Service en terrasse le samedi et le dimanche.'),
  once(D(3002), D(1002), 'event', 'Hôte·sse au salon de l’auto', 'events', [2500, 'day'], 12, 13, '09:00', '17:00', 1123, 'Route de l’aéroport, Es Sénia', 6, ['host', 'reception'], ['ar', 'fr', 'en'], 'Accueil et orientation des visiteurs pendant deux jours.'),
  once(D(3003), D(1003), 'mission', 'Inventaire de la rentrée', 'sales', [2200, 'day'], 9, null, '09:00', '17:00', 891, 'Rue Abane Ramdane, Constantine', 3, ['logistics', 'excel'], ['ar', 'fr'], 'Compter et saisir le stock. Repas offert.'),
  recurring(D(3004), D(1003), 'job', 'Cours de physique au collège', 'tutoring', [700, 'hour'], 32, '09:00', '12:00', 891, 'Rue Abane Ramdane, Constantine', 1, ['physics', 'tutoring'], ['ar', 'fr'], 'Petits groupes le samedi matin.'),
  once(D(3005), D(1004), 'event', 'Nettoyage de la plage', 'events', null, 6, null, '08:00', '12:00', 846, 'Maison de jeunes, El Bouni', 15, ['logistics'], ['ar', 'fr'], 'Matinée de nettoyage. Attestation de bénévolat.'),
  recurring(D(3006), D(1005), 'mission', 'Plonge le vendredi midi', 'service', [1500, 'day'], 16, '11:00', '16:00', 729, 'Avenue du 8 Mai 1945, Sétif', 1, ['dishwashing'], ['ar'], 'Aide en cuisine pendant le service du vendredi.'),
  recurring(D(3007), D(1006), 'job', 'Serveur·se l’après-midi', 'service', [250, 'hour'], 37, '14:00', '18:00', 443, 'Place de l’Émir Abdelkader, Tlemcen', 1, ['service', 'barista'], ['ar', 'fr'], 'Lundi, mercredi et samedi après-midi.'),
  recurring(D(3008), D(1007), 'mission', 'Animateur·rice pour enfants', 'events', [2000, 'day'], 96, '10:00', '17:00', 187, 'Route des Aiguades, Béjaïa', 1, ['animation'], ['ar', 'fr', 'ber'], 'Animer le club enfants le week-end.'),
  recurring(D(3009), D(1008), 'job', 'Cours d’anglais pour lycéens', 'tutoring', [750, 'hour'], 10, '17:00', '19:00', 549, 'Nouvelle ville, Tizi Ouzou', 1, ['english', 'tutoring'], ['fr', 'en', 'ber'], 'Mardi et jeudi soir, niveau terminale.'),
  recurring(D(3010), D(1009), 'mission', 'Vente de plantes le week-end', 'sales', [1600, 'day'], 96, '08:00', '13:00', 290, 'Route nationale 1, Boufarik', 1, ['sales'], ['ar', 'fr'], 'Conseil et caisse à la pépinière.'),
  recurring(D(3011), D(1010), 'mission', 'Tri des dattes (récolte)', 'other', [1700, 'day'], 64, '07:00', '12:00', 233, 'Zone d’activités, Biskra', 5, ['logistics'], ['ar'], 'Trier et emballer les dattes le dimanche matin.'),
  recurring(D(3012), D(1011), 'job', 'Assistant·e en réparation de téléphones', 'other', [1200, 'day'], 4, '14:00', '18:00', 1101, 'Rue du 1er Novembre, Ouargla', 1, ['tech'], ['ar', 'fr'], 'Le mercredi après-midi, à l’atelier.'),
];

// ── QA (sign in with the QA password, from the environment only) ──────────
//
// | Account (…@debrjournya.test) | Role     | State                                                |
// |------------------------------|----------|------------------------------------------------------|
// | qa.cafe                      | employer | « QA Café Bab Ezzouar », 3 open posts (at the limit) |
// | qa.librairie                 | employer | « QA Librairie Hydra », 1 post, 3 applicants         |
// | qa.asso                      | employer | « QA Association Kouba », verified: unpaid event     |
// | qa.employeur.neuf            | employer | no company yet → C1                                  |
// | qa.amina                     | student  | Bab Ezzouar, service; sent + accepted                |
// | qa.karim                     | student  | Hydra, tutoring; viewed + invited by the café        |
// | qa.sofia                     | student  | Kouba, events; accepted + refused                    |
// | qa.etudiant.neuf             | student  | role chosen, no profile → B1                         |

const qaAccounts: Account[] = [
  { id: Q(201), email: 'qa.cafe@debrjournya.test', role: 'employer', phone: '+213550000201' },
  { id: Q(202), email: 'qa.librairie@debrjournya.test', role: 'employer', phone: '+213550000202' },
  { id: Q(203), email: 'qa.asso@debrjournya.test', role: 'employer', phone: '+213550000203' },
  { id: Q(204), email: 'qa.employeur.neuf@debrjournya.test', role: 'employer', phone: '+213550000204' },
  { id: Q(101), email: 'qa.amina@debrjournya.test', role: 'student', phone: '+213660000101' },
  { id: Q(102), email: 'qa.karim@debrjournya.test', role: 'student', phone: '+213660000102' },
  { id: Q(103), email: 'qa.sofia@debrjournya.test', role: 'student', phone: '+213660000103' },
  { id: Q(104), email: 'qa.etudiant.neuf@debrjournya.test', role: 'student', phone: '+213660000104' },
];

const qaEmployers: Employer[] = [
  { id: Q(201), name: 'QA Café Bab Ezzouar', activity: 'food', commune_id: 558, address: 'Cité 5 Juillet, Bab Ezzouar', description: 'Café de test pour l’équipe (QA).', verified: false },
  { id: Q(202), name: 'QA Librairie Hydra', activity: 'shop', commune_id: 589, address: HY, description: 'Librairie de test pour l’équipe (QA).', verified: false },
  // Verified: may post unpaid events (CLAUDE.md §3).
  { id: Q(203), name: 'QA Association Kouba', activity: 'association', commune_id: 591, address: KO, description: 'Association de test pour l’équipe (QA).', verified: true },
];

const qaStudents: Student[] = [
  // Afternoons and evenings, every day.
  { id: Q(101), full_name: 'Amina Qa', university: 'usthb', field_of_study: 'cs', study_year: 'l3', commune_id: 558, languages: ['ar', 'fr'], bio: 'Étudiante de test (QA).', skills: ['service', 'barista', 'cashier'], work_types: ['part_time'], availability: 107374182 },
  // Evenings, every day.
  { id: Q(102), full_name: 'Karim Qa', university: 'alger1', field_of_study: 'math', study_year: 'm1', commune_id: 589, languages: ['ar', 'fr', 'en'], bio: 'Étudiant de test (QA).', skills: ['tutoring', 'math', 'english', 'sales'], work_types: ['part_time'], availability: 71582788 },
  // Weekends all day, and every afternoon.
  { id: Q(103), full_name: 'Sofia Qa', university: 'alger2', field_of_study: 'english', study_year: 'l2', commune_id: 591, languages: ['ar', 'fr', 'en'], bio: 'Étudiante de test (QA).', skills: ['reception', 'logistics', 'animation', 'service'], work_types: ['part_time', 'contract'], availability: 124920354 },
];

const CA = 'Cité 5 Juillet, Bab Ezzouar';

const qaPosts: Post[] = [
  // QA Café: three open posts, so « Publier » shows the 3-post limit.
  recurring(Q(301), Q(201), 'job', 'QA Barista du soir', 'service', [300, 'hour'], 10, '17:00', '21:00', 558, CA, 2, ['barista', 'service'], ['ar', 'fr'], 'Préparer les boissons le mardi et le jeudi soir.'),
  recurring(Q(302), Q(201), 'mission', 'QA Serveur·se le week-end', 'service', [1800, 'day'], 96, '12:00', '18:00', 558, CA, 2, ['service', 'cashier'], ['ar', 'fr'], 'Service en salle le samedi et le dimanche après-midi.'),
  recurring(Q(303), Q(201), 'mission', 'QA Plonge le vendredi', 'service', [1500, 'day'], 16, '12:00', '16:00', 558, CA, 1, ['dishwashing'], ['ar'], ''),
  // QA Librairie: one post, several applicants.
  recurring(Q(311), Q(202), 'job', 'QA Vendeur·se en librairie', 'sales', [25000, 'month'], 5, '17:00', '21:00', 589, HY, 2, ['sales', 'cashier'], ['ar', 'fr'], 'Conseil et caisse, lundi et mercredi soir.'),
  // QA Association (verified): unpaid volunteering + a paid event.
  once(Q(321), Q(203), 'event', 'QA Collecte solidaire', 'events', null, 9, null, '14:00', '17:00', 591, KO, 5, ['logistics', 'reception'], ['ar', 'fr'], 'Accueillir les donateurs et trier les dons. Attestation de bénévolat.'),
  once(Q(322), Q(203), 'event', 'QA Accueil au salon', 'events', [2000, 'day'], 16, 17, '13:00', '18:00', 591, KO, 3, ['reception', 'host'], ['ar', 'fr', 'en'], 'Orienter les visiteurs pendant les deux jours du salon.'),
];

const qaApplications: Application[] = [
  // Librairie: Amina accepted, Karim viewed, Sofia still « Envoyée ».
  { post_id: Q(311), student_id: Q(101), message: '', cv_language: 'fr', then: 'accepted' },
  { post_id: Q(311), student_id: Q(102), message: 'Disponible le soir.', cv_language: null, then: 'viewed' },
  { post_id: Q(311), student_id: Q(103), message: '', cv_language: 'fr' },
  // Café: Sofia accepted for the week-end; Amina's barista application stays « Envoyée ».
  { post_id: Q(301), student_id: Q(101), message: 'Bonjour, je suis libre le mardi et le jeudi soir.', cv_language: 'fr' },
  { post_id: Q(302), student_id: Q(103), message: 'Je travaille déjà le week-end, motivée.', cv_language: 'fr', then: 'accepted' },
  // Association: Sofia refused for the collecte.
  { post_id: Q(321), student_id: Q(103), message: '', cv_language: 'fr', then: 'declined' },
];

/** The café invites Karim to the barista job (C8 → B10 « Invitations »). */
const qaInvitations = [{ post_id: Q(301), student_id: Q(102) }];

export const seed = {
  demo: {
    accounts: [
      ...demoEmployers.map(([, user, phone, e]): Account => ({ id: e.id, email: `${user}@debrjournya.invalid`, role: 'employer', phone })),
      ...demoStudents.map(([n, user, phone]): Account => ({ id: D(n), email: `${user}@debrjournya.invalid`, role: 'student', phone })),
    ],
    employers: demoEmployers.map(([, , , e]) => e),
    students: demoStudents.map(([n, , , s]): Student => ({ id: D(n), bio: '', ...s })),
    posts: demoPosts,
    applications: [] as Application[],
    invitations: [] as Array<{ post_id: string; student_id: string }>,
  },
  qa: {
    accounts: qaAccounts,
    employers: qaEmployers,
    students: qaStudents,
    posts: qaPosts,
    applications: qaApplications,
    invitations: qaInvitations,
  },
};
