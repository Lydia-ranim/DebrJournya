// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'DebrJournya';

  @override
  String get splashTagline => 'Le job qui s’adapte à ton emploi du temps';

  @override
  String get mascotLabel => 'Jobby, la mascotte';

  @override
  String get loadingLabel => 'Chargement';

  @override
  String get commonComingSoon => 'Bientôt disponible';

  @override
  String get languageTitle => 'Choisis ta langue';

  @override
  String get languageLead =>
      'Tu pourras la changer à tout moment dans les réglages.';

  @override
  String get languageTileLabel => 'FR';

  @override
  String get languageName => 'Français';

  @override
  String get languageDescription => 'Toute l’application en français.';

  @override
  String get onboardingSkip => 'Passer';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingStart => 'Commencer';

  @override
  String get onboarding1Title => 'Trouve un job flexible';

  @override
  String get onboarding1Lead =>
      'Missions, jobs et événements près de chez toi, qui respectent tes cours.';

  @override
  String get onboarding2Title => 'Remplis tes créneaux, vite';

  @override
  String get onboarding2Lead =>
      'Indique tes disponibilités une fois. On te propose ce qui colle.';

  @override
  String get onboarding3Title => 'Construis ton CV';

  @override
  String get onboarding3Lead =>
      'Chaque mission terminée s’ajoute à ton CV, prêt à envoyer.';

  @override
  String onboardingProgress(int current, int total) {
    return 'Page $current sur $total';
  }

  @override
  String get commonBack => 'Retour';

  @override
  String get commonNoConnection =>
      'Pas de connexion. Réessaie dans un instant.';

  @override
  String get commonSignOut => 'Se déconnecter';

  @override
  String get commonTooManyRequests =>
      'Trop de demandes. Réessaie dans quelques minutes.';

  @override
  String get codeTitle => 'Entre le code';

  @override
  String get codeTitleSignUp => 'Vérifie ton e-mail';

  @override
  String codeFieldLabel(int count) {
    return 'Code à $count chiffres';
  }

  @override
  String codeResendIn(String time) {
    return 'Renvoyer le code dans $time';
  }

  @override
  String get codeResend => 'Renvoyer le code';

  @override
  String get codeVerify => 'Vérifier';

  @override
  String codeWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Code incorrect, il te reste $count essais.',
      one: 'Code incorrect, il te reste 1 essai.',
    );
    return '$_temp0';
  }

  @override
  String get codeNoTriesLeft => 'Trop d’essais. Demande un nouveau code.';

  @override
  String get codeExpired => 'Code expiré, demande un nouveau code.';

  @override
  String get roleTitle1 => 'Bienvenue !';

  @override
  String get roleTitle2 => 'Que viens-tu faire ici ?';

  @override
  String get roleLead => 'Tu pourras ajouter l’autre rôle plus tard.';

  @override
  String get roleStudentTitle => 'Je cherche du travail';

  @override
  String get roleStudentText =>
      'Jobs, missions et bénévolat qui respectent ton emploi du temps.';

  @override
  String get roleEmployerTitle => 'Je recrute';

  @override
  String get roleEmployerText =>
      'Publie une annonce et trouve des étudiants disponibles en quelques minutes.';

  @override
  String get commonUnexpectedError =>
      'Un problème est survenu. Réessaie dans un instant.';

  @override
  String get authEmailLabel => 'Adresse e-mail';

  @override
  String get authEmailHint => 'toi@exemple.com';

  @override
  String get authPasswordLabel => 'Mot de passe';

  @override
  String get authPasswordHelper => '8 caractères minimum.';

  @override
  String get authShowPassword => 'Afficher le mot de passe';

  @override
  String get authHidePassword => 'Masquer le mot de passe';

  @override
  String get authOr => 'ou';

  @override
  String get authWithGoogle => 'Continuer avec Google';

  @override
  String get authWithFacebook => 'Continuer avec Facebook';

  @override
  String get authInvalidEmail => 'Adresse e-mail invalide.';

  @override
  String get authPasswordTooShort => '8 caractères minimum.';

  @override
  String get authWrongCredentials => 'E-mail ou mot de passe incorrect.';

  @override
  String get authEmailTaken =>
      'Un compte existe déjà avec cette adresse. Connecte-toi.';

  @override
  String get signInTitle => 'Content de te revoir';

  @override
  String get signInLead =>
      'Connecte-toi pour retrouver tes offres et tes candidatures.';

  @override
  String get signInForgot => 'Mot de passe oublié ?';

  @override
  String get signInButton => 'Se connecter';

  @override
  String get signInNoAccount => 'Pas encore de compte ? Créer un compte';

  @override
  String get signInCreateLink => 'Créer un compte';

  @override
  String get signUpTitle => 'Crée ton compte';

  @override
  String get signUpLead =>
      'Un e-mail et un mot de passe suffisent. On t’envoie un code pour vérifier ton adresse.';

  @override
  String get signUpButton => 'Créer mon compte';

  @override
  String get signUpHaveAccount => 'Déjà un compte ? Se connecter';

  @override
  String get signUpSignInLink => 'Se connecter';

  @override
  String codeSentToEmail(String email) {
    return 'Envoyé à $email.';
  }

  @override
  String get codeChangeEmail => 'Changer d’adresse';

  @override
  String get forgotTitle => 'Mot de passe oublié';

  @override
  String get forgotLead =>
      'Entre ton e-mail : on t’envoie un code pour choisir un nouveau mot de passe.';

  @override
  String get forgotButton => 'Envoyer le code';

  @override
  String get newPasswordTitle => 'Nouveau mot de passe';

  @override
  String get newPasswordLead =>
      'Choisis un mot de passe que tu n’utilises pas ailleurs.';

  @override
  String get newPasswordButton => 'Enregistrer';

  @override
  String get authConsent =>
      'J’accepte les conditions d’utilisation et la politique de confidentialité.';

  @override
  String get authTerms => 'conditions d’utilisation';

  @override
  String get authPrivacy => 'politique de confidentialité';

  @override
  String get codeLinkHint =>
      'Tu as reçu un lien plutôt qu’un code ? Ouvre-le sur ce téléphone.';

  @override
  String commonAmount(String amount) {
    return '$amount DA';
  }

  @override
  String fmtPerUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'hour': '/ h',
      'day': '/ jour',
      'service': '/ service',
      'other': '/ mois',
    });
    return '$_temp0';
  }

  @override
  String fmtDayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'lun.',
      'tue': 'mar.',
      'wed': 'mer.',
      'thu': 'jeu.',
      'fri': 'ven.',
      'sat': 'sam.',
      'other': 'dim.',
    });
    return '$_temp0';
  }

  @override
  String fmtDayChip(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'Lun',
      'tue': 'Mar',
      'wed': 'Mer',
      'thu': 'Jeu',
      'fri': 'Ven',
      'sat': 'Sam',
      'other': 'Dim',
    });
    return '$_temp0';
  }

  @override
  String fmtMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'janv.',
      'm2': 'févr.',
      'm3': 'mars',
      'm4': 'avr.',
      'm5': 'mai',
      'm6': 'juin',
      'm7': 'juil.',
      'm8': 'août',
      'm9': 'sept.',
      'm10': 'oct.',
      'm11': 'nov.',
      'other': 'déc.',
    });
    return '$_temp0';
  }

  @override
  String fmtTwo(String first, String second) {
    return '$first & $second';
  }

  @override
  String fmtList(String items, String last) {
    return '$items & $last';
  }

  @override
  String get fmtListSeparator => ', ';

  @override
  String fmtDayRange(String first, String last) {
    return '$first–$last';
  }

  @override
  String get fmtEveryDay => 'Tous les jours';

  @override
  String fmtHour(String hour) {
    return '${hour}h';
  }

  @override
  String fmtHourMinute(String hour, String minute) {
    return '${hour}h$minute';
  }

  @override
  String fmtTimeRange(String start, String end) {
    return '$start–$end';
  }

  @override
  String fmtDate(String day, String month) {
    return '$day $month';
  }

  @override
  String fmtWeekdayDate(String weekday, String date) {
    return '$weekday $date';
  }

  @override
  String fmtDateRangeSameMonth(String from, String to, String month) {
    return '$from–$to $month';
  }

  @override
  String fmtDateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String fmtKm(String km) {
    return '$km km';
  }

  @override
  String get fmtUnderOneKm => '< 1 km';

  @override
  String get fmtAgoNow => 'à l’instant';

  @override
  String fmtAgoMinutes(int n) {
    return 'il y a $n min';
  }

  @override
  String fmtAgoHours(int n) {
    return 'il y a $n h';
  }

  @override
  String get fmtYesterday => 'hier';

  @override
  String fmtAgoDays(int n) {
    return 'il y a $n j';
  }

  @override
  String commonStepOf(int step, int total) {
    return 'Étape $step sur $total';
  }

  @override
  String get commonSearchHint => 'Rechercher…';

  @override
  String commonAddCustom(String text) {
    return 'Ajouter « $text »';
  }

  @override
  String get commonNoResult => 'Aucun résultat';

  @override
  String get commonChoose => 'Choisir';

  @override
  String commonCharCount(int count, int max) {
    return '$count / $max caractères';
  }

  @override
  String commonCountOf(int count, int max) {
    return '$count / $max';
  }

  @override
  String get commonContinue => 'Continuer';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonLater => 'Plus tard';

  @override
  String commonRemove(String item) {
    return 'Retirer $item';
  }

  @override
  String get commonPhoneLabel => 'Téléphone';

  @override
  String get commonPhoneInvalid =>
      'Numéro invalide : 9 chiffres commençant par 5, 6 ou 7.';

  @override
  String get commonContactNotAllowed =>
      'Pas de numéro, d’e-mail ni de lien ici : les contacts sont partagés après acceptation.';

  @override
  String get commonPickRequired => 'Choisis une option.';

  @override
  String commonSlot(String slot) {
    String _temp0 = intl.Intl.selectLogic(slot, {
      'morning': 'Matin',
      'afternoon': 'Après-midi',
      'evening': 'Soir',
      'other': 'Nuit',
    });
    return '$_temp0';
  }

  @override
  String get b1Title => 'Ton profil';

  @override
  String get b1Name => 'Nom complet';

  @override
  String get b1NameError => 'Écris ton prénom et ton nom.';

  @override
  String get b1PhoneHelper =>
      'Visible seulement par les employeurs qui t’acceptent.';

  @override
  String get b1University => 'Université';

  @override
  String get b1UniversityPick => 'Ton université';

  @override
  String get b1UniversityHint => 'Rechercher une université…';

  @override
  String get b1Field => 'Filière';

  @override
  String get b1FieldPick => 'Ta filière';

  @override
  String get b1FieldHint => 'Rechercher une filière…';

  @override
  String get b1Year => 'Année';

  @override
  String get b1YearPick => 'Ton année d’études';

  @override
  String get b1City => 'Ville';

  @override
  String get b1CityPick => 'Ta commune';

  @override
  String get b1CityHint => 'Rechercher une commune…';

  @override
  String get b1CityEmpty => 'Tape le nom de ta commune ou de ta wilaya.';

  @override
  String get b1Languages => 'Langues';

  @override
  String get b1Bio => 'Bio courte';

  @override
  String get b1BioHint => 'Ex. M1 informatique, dispo surtout le week-end.';

  @override
  String get b2Title => 'Tes compétences';

  @override
  String get b2Lead => 'Choisis jusqu’à 10 compétences.';

  @override
  String get b2Search => 'Rechercher une compétence';

  @override
  String get b2SearchHint => 'Ex. caisse, Excel, animation…';

  @override
  String get b2AddOwn => 'Ajouter ma propre compétence';

  @override
  String get b2AddOwnTitle => 'Ta compétence';

  @override
  String get b2AddOwnHint => 'Ex. Photoshop, couture…';

  @override
  String get b2AddOwnButton => 'Ajouter';

  @override
  String get b2Max =>
      'Tu as déjà 10 compétences. Retires-en une pour en choisir une autre.';

  @override
  String get b2TooShort => 'Écris au moins 2 caractères.';

  @override
  String get b2NoMatch =>
      'Aucune compétence ne correspond. Ajoute la tienne ci-dessous.';

  @override
  String get b3Title => 'Tes préférences';

  @override
  String get b3Lead =>
      'Dis-nous comment tu veux travailler. On met en avant les offres qui te correspondent.';

  @override
  String get b3WorkType => 'Type de travail';

  @override
  String get b3PartTime => 'Temps partiel';

  @override
  String get b3PartTimeText =>
      'Quelques heures par semaine, compatible avec les cours';

  @override
  String get b3FullTime => 'Temps plein';

  @override
  String get b3FullTimeText => 'Pendant les vacances ou après les études';

  @override
  String get b3Contract => 'Avec contrat';

  @override
  String get b3ContractText => 'CDD ou contrat de mission déclaré';

  @override
  String get b3Moments => 'Moments préférés';

  @override
  String get b3AdjustDays => 'Ajuster jour par jour';

  @override
  String get b3CustomDays => 'horaires ajustés jour par jour';

  @override
  String get b3Summary => 'Ton choix :';

  @override
  String get b3MomentsRequired =>
      'Choisis au moins un moment pour voir des offres « Pour toi ».';

  @override
  String get b3Finish => 'Terminer et voir les offres';

  @override
  String get availTitle => 'Mes disponibilités';

  @override
  String get availLead =>
      'Touche une case pour dire quand tu es libre. Les offres « Pour toi » en dépendent.';

  @override
  String availCell(String day, String slot) {
    return '$day, $slot';
  }

  @override
  String get availEmpty => 'Choisis au moins une case.';

  @override
  String get availSaved => 'Disponibilités enregistrées.';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get c1Title => 'Ton entreprise';

  @override
  String get c1Name => 'Nom de l’établissement';

  @override
  String get c1NameError =>
      'Écris le nom de ton établissement (2 caractères au moins).';

  @override
  String get c1Activity => 'Type d’activité';

  @override
  String get c1ActivityPick => 'Choisis ton activité';

  @override
  String get c1Wilaya => 'Wilaya';

  @override
  String get c1WilayaPick => 'Choisis ta wilaya';

  @override
  String get c1WilayaHint => 'Nom ou numéro de la wilaya';

  @override
  String get c1Commune => 'Commune';

  @override
  String get c1CommunePick => 'Choisis ta commune';

  @override
  String get c1CommuneHint => 'Rechercher une commune';

  @override
  String get c1CommuneFirst => 'Choisis d’abord la wilaya.';

  @override
  String get c1Address => 'Adresse';

  @override
  String get c1AddressHint => 'Ex. 12 rue de la République';

  @override
  String get c1AddressError =>
      'Écris l’adresse où les étudiants viendront travailler.';

  @override
  String get c1Phone => 'Téléphone de contact';

  @override
  String get c1PhoneHelper => 'Partagé seulement avec les candidats acceptés.';

  @override
  String get c1Description => 'Courte description';

  @override
  String get c1DescriptionHint =>
      'Ce que fait ton établissement, quand tu recrutes…';

  @override
  String geoWilayaCode(String code, String name) {
    return '$code · $name';
  }

  @override
  String get navPosts => 'Annonces';

  @override
  String get navCandidates => 'Candidats';

  @override
  String get navAlerts => 'Alertes';

  @override
  String get navCompany => 'Entreprise';

  @override
  String get navHome => 'Accueil';

  @override
  String get navApplications => 'Candidatures';

  @override
  String get navCv => 'Mon CV';

  @override
  String get navProfile => 'Profil';

  @override
  String get soonTitle => 'Bientôt disponible';

  @override
  String get soonAlerts =>
      'Les alertes arrivent bientôt. En attendant, les nouvelles candidatures s’affichent dans « Mes annonces ».';

  @override
  String get soonCv =>
      'Ton CV automatique arrive bientôt. Ton profil est déjà joint à chaque candidature.';

  @override
  String get commonCancel => 'Annuler';

  @override
  String postKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'job': 'Job',
      'mission': 'Mission',
      'event': 'Événement',
      'other': 'Job',
    });
    return '$_temp0';
  }

  @override
  String postCategory(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'service': 'Service · restauration',
      'events': 'Événements',
      'tutoring': 'Tutorat · cours',
      'sales': 'Vente · commerce',
      'other': 'Autre',
    });
    return '$_temp0';
  }

  @override
  String postCategoryShort(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'service': 'Service',
      'events': 'Événements',
      'tutoring': 'Tutorat',
      'sales': 'Vente',
      'other': 'Autre',
    });
    return '$_temp0';
  }

  @override
  String postStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'open': 'Ouverte',
      'filled': 'Pourvue',
      'closed': 'Fermée',
      'other': 'Ouverte',
    });
    return '$_temp0';
  }

  @override
  String postPayUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'hour': 'Heure',
      'day': 'Jour',
      'service': 'Service',
      'month': 'Mois',
      'other': 'Service',
    });
    return '$_temp0';
  }

  @override
  String get postUnpaid => 'Non rémunéré';

  @override
  String get postUnpaidTag => 'Non rémunéré · Bénévolat';

  @override
  String get postSee => 'Voir';

  @override
  String get postVerified => 'Vérifié';

  @override
  String postMatch(int match) {
    return '$match%';
  }

  @override
  String postMatchLabel(String value) {
    return 'Correspondance $value %';
  }

  @override
  String get c4Title => 'Mes annonces';

  @override
  String c4FilterAll(int count) {
    return 'Toutes ($count)';
  }

  @override
  String get c4FilterOpen => 'Ouvertes';

  @override
  String get c4FilterFilled => 'Pourvues';

  @override
  String get c4FilterClosed => 'Fermées';

  @override
  String c4Candidates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count candidats',
      one: '1 candidat',
      zero: 'Aucun candidat',
    );
    return '$_temp0';
  }

  @override
  String c4New(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles',
      one: '1 nouvelle',
    );
    return '$_temp0';
  }

  @override
  String c4Filled(int accepted, int places) {
    return '$accepted/$places pourvues';
  }

  @override
  String get c4Publish => 'Publier';

  @override
  String get c4EmptyTitle => 'Pas encore d’annonce';

  @override
  String get c4EmptyText =>
      'Publie ta première annonce : les étudiants disponibles autour de toi la verront tout de suite.';

  @override
  String get c4EmptyAction => 'Publier une annonce';

  @override
  String get c4NoneInFilter => 'Aucune annonce ici pour l’instant.';

  @override
  String get c4Limit =>
      'Tu as déjà 3 annonces ouvertes. Clôtures-en une pour en publier une autre.';

  @override
  String get c3Title => 'Nouvelle annonce';

  @override
  String get c3Type => 'Type';

  @override
  String get c3TitleLabel => 'Titre';

  @override
  String get c3TitleHint => 'Ex. Serveur·se en café';

  @override
  String get c3TitleError => 'Écris un titre (3 caractères au moins).';

  @override
  String get c3Category => 'Catégorie';

  @override
  String get c3CategoryPick => 'Choisis une catégorie';

  @override
  String get c3Pay => 'Rémunération';

  @override
  String get c3Paid => 'Payé';

  @override
  String get c3UnpaidEventsOnly =>
      '« Non rémunéré » est réservé aux événements (bénévolat).';

  @override
  String get c3UnpaidNeedsVerified =>
      'Le bénévolat est réservé aux organisateurs vérifiés. La vérification arrive bientôt dans l’app.';

  @override
  String get c3Amount => 'Montant';

  @override
  String get c3AmountError => 'Indique le montant.';

  @override
  String get c3Per => 'Par';

  @override
  String get c3PerPick => 'Payé par…';

  @override
  String get c3When => 'Quand ?';

  @override
  String get c3Once => 'Date unique';

  @override
  String get c3Recurring => 'Récurrent';

  @override
  String get c3DaysError => 'Choisis au moins un jour.';

  @override
  String get c3Date => 'Date';

  @override
  String get c3DateUntil => 'Jusqu’au (facultatif)';

  @override
  String get c3DateError => 'Choisis une date à venir.';

  @override
  String get c3DateUntilError =>
      'Choisis une fin après le début, 60 jours au plus.';

  @override
  String get c3Start => 'Début';

  @override
  String get c3End => 'Fin';

  @override
  String get c3TimesError => 'La fin doit être différente du début.';

  @override
  String get c3Address => 'Adresse';

  @override
  String get c3AddressHelper => 'Pré-remplie depuis ton profil.';

  @override
  String get c3CommuneEmpty => 'Tape le nom de la commune.';

  @override
  String get c3Places => 'Nombre de personnes';

  @override
  String get c3PlacesHint => 'Places à pourvoir';

  @override
  String get c3Less => 'Moins';

  @override
  String get c3More => 'Plus';

  @override
  String get c3Skills => 'Compétences demandées';

  @override
  String get c3AddSkill => 'Ajouter';

  @override
  String get c3SkillsPick => 'Ajouter une compétence';

  @override
  String get c3Languages => 'Langues';

  @override
  String get c3Description => 'Description (optionnelle)';

  @override
  String get c3DescriptionHint =>
      'Les tâches, l’ambiance, ce qui est offert (repas, transport…)';

  @override
  String get c3Preview => 'Aperçu';

  @override
  String get previewInfo => 'Voici comment les étudiants verront ton annonce.';

  @override
  String get previewInFeed => 'Dans le fil';

  @override
  String get previewSummary => 'Récapitulatif';

  @override
  String get previewWhen => 'Quand';

  @override
  String get previewWhere => 'Lieu';

  @override
  String get previewPlaces => 'Places';

  @override
  String get previewSkills => 'Compétences';

  @override
  String get previewEdit => 'Modifier';

  @override
  String previewAvailableCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étudiants',
      one: '1 étudiant',
    );
    return '$_temp0';
  }

  @override
  String previewAvailableRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'à moins de 10 km sont disponibles sur ces créneaux.',
      one: 'à moins de 10 km est disponible sur ces créneaux.',
    );
    return '$_temp0';
  }

  @override
  String get previewAvailableNone =>
      'Pas encore d’étudiant disponible à moins de 10 km sur ces créneaux. Ton annonce reste visible dans le fil.';

  @override
  String get previewNeedsCompany =>
      'Complète d’abord le profil de ton entreprise.';

  @override
  String get publishedTitle => 'C’est fait !';

  @override
  String get publishedText =>
      'Ton annonce est en ligne. Les candidatures arrivent dans tes annonces.';

  @override
  String get publishedView => 'Voir mon annonce';

  @override
  String get publishedHome => 'Retour à l’accueil';

  @override
  String get c5Title => 'Annonce';

  @override
  String c5StatApplications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'candidatures',
      one: 'candidature',
    );
    return '$_temp0';
  }

  @override
  String c5StatNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'nouvelles',
      one: 'nouvelle',
    );
    return '$_temp0';
  }

  @override
  String get c5StatFilled => 'pourvues';

  @override
  String get c5SeeCandidates => 'Voir les candidats';

  @override
  String c5CandidatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count candidatures',
      one: '1 candidature',
      zero: 'Aucune candidature pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String c5CandidatesNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ', dont $count nouvelles',
      one: ', dont 1 nouvelle',
    );
    return '$_temp0';
  }

  @override
  String get c5Summary => 'Résumé';

  @override
  String get c5Close => 'Clôturer';

  @override
  String get c5CloseTitle => 'Clôturer cette annonce ?';

  @override
  String get c5CloseText =>
      'Elle disparaît du fil et plus personne ne peut postuler. Les candidats déjà acceptés gardent ton contact.';

  @override
  String get c5CloseConfirm => 'Clôturer l’annonce';

  @override
  String get c5Closed => 'Annonce clôturée.';

  @override
  String get c5NotFound => 'Cette annonce n’existe plus.';

  @override
  String get errorTitle => 'Oups, ça n’a pas marché';

  @override
  String get errorText =>
      'On n’a pas pu charger cette page. Ce n’est pas de ta faute, réessaie dans un instant.';

  @override
  String get offlineTitle => 'Pas de connexion';

  @override
  String get offlineText =>
      'Vérifie ton Wi-Fi ou tes données mobiles, puis réessaie.';

  @override
  String get commonCurrency => 'DA';

  @override
  String get c3Commune => 'Commune';

  @override
  String get c3CommunePick => 'Commune du lieu de travail';

  @override
  String get c3TimePick => 'Choisir l’heure';

  @override
  String fmtDayLong(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'lundi',
      'tue': 'mardi',
      'wed': 'mercredi',
      'thu': 'jeudi',
      'fri': 'vendredi',
      'sat': 'samedi',
      'other': 'dimanche',
    });
    return '$_temp0';
  }

  @override
  String fmtSlotInline(String slot) {
    String _temp0 = intl.Intl.selectLogic(slot, {
      'morning': 'matin',
      'afternoon': 'après-midi',
      'evening': 'soir',
      'other': 'nuit',
    });
    return '$_temp0';
  }

  @override
  String fmtDaySlot(String day, String slot) {
    return '$day $slot';
  }

  @override
  String fmtListAnd(String first, String last) {
    return '$first et $last';
  }

  @override
  String fmtFreeSlots(String slots, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sont libres',
      one: 'est libre',
    );
    return '$slots $_temp0 dans ton calendrier.';
  }

  @override
  String get b4Hello => 'Bonjour,';

  @override
  String get b4SearchHint => 'Rechercher un job, une ville…';

  @override
  String get b4SearchClear => 'Effacer la recherche';

  @override
  String b4Kind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'job': 'Jobs',
      'mission': 'Missions',
      'other': 'Événements',
    });
    return '$_temp0';
  }

  @override
  String get b4ForYou => 'Pour toi';

  @override
  String get b4All => 'Tout';

  @override
  String b4Category(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'all': 'Tout',
      'service': 'Service',
      'events': 'Événements',
      'tutoring': 'Tutorat',
      'sales': 'Vente',
      'other': 'Autre',
    });
    return '$_temp0';
  }

  @override
  String get b4HintForYou =>
      'Près de chez toi, selon tes dispos et tes compétences';

  @override
  String get b4HintAll =>
      'Toutes les offres, partout, les plus récentes d’abord';

  @override
  String get b4See => 'Voir';

  @override
  String get b4Offline => 'Hors ligne : voici les dernières offres chargées.';

  @override
  String get b4EmptyTitle => 'Rien pour l’instant';

  @override
  String get b4EmptyText =>
      'Aucune offre près de chez toi ne tombe dans tes créneaux. Élargis tes disponibilités ou regarde toutes les offres.';

  @override
  String get b4EmptyEdit => 'Modifier mes disponibilités';

  @override
  String get b4EmptySeeAll => 'Voir toutes les offres';

  @override
  String get b4EmptyAllText =>
      'Aucune offre ouverte pour le moment. Reviens un peu plus tard.';

  @override
  String get b4NoResultTitle => 'Aucun résultat';

  @override
  String b4NoResultSearch(String query) {
    return 'Pas d’offre pour « $query ». Essaie un autre mot ou retire un filtre.';
  }

  @override
  String get b4NoResultCategory =>
      'Pas d’offre dans cette catégorie pour l’instant.';

  @override
  String get b4Reset => 'Réinitialiser les filtres';

  @override
  String postPlaceKm(String place, String distance) {
    return '$place · $distance';
  }

  @override
  String get postApplied => 'Candidature envoyée';

  @override
  String b7Dates(String recurring) {
    String _temp0 = intl.Intl.selectLogic(recurring, {
      'true': 'Dates',
      'other': 'Date',
    });
    return '$_temp0';
  }

  @override
  String get b7Hours => 'Horaires';

  @override
  String get b7Places => 'Places restantes';

  @override
  String b7PlacesValue(int left, int total) {
    return '$left sur $total';
  }

  @override
  String get b7Distance => 'Distance';

  @override
  String get b8Place => 'Lieu';

  @override
  String get b7FitTitle => 'Ça colle à tes dispos';

  @override
  String get b7NoFitTitle => 'En dehors de tes dispos';

  @override
  String get b7NoFitText =>
      'Ces horaires ne tombent pas dans tes créneaux libres. Tu peux quand même postuler.';

  @override
  String get b7Address => 'Adresse';

  @override
  String get b7Description => 'Description';

  @override
  String get b7Requirements => 'Prérequis';

  @override
  String b7OwnedSkill(String skill) {
    return '$skill (tu l’as)';
  }

  @override
  String get b7Apply => 'Postuler';

  @override
  String get b8Join => 'Participer';

  @override
  String get b7Closed => 'Annonce fermée';

  @override
  String get b7Full => 'Complet';

  @override
  String get b7NotFound => 'Cette offre n’est plus disponible.';

  @override
  String get b7Unverified => 'Non vérifié';

  @override
  String get b8GainsTitle => 'Ce que tu y gagnes';

  @override
  String get b8Gain1Title => 'Attestation de participation';

  @override
  String get b8Gain1Text =>
      'Demande-la à l’organisateur à la fin de l’événement.';

  @override
  String get b8Gain2Title => 'Expérience terrain';

  @override
  String get b8Gain2Text =>
      'Une vraie expérience à mettre en avant sur ton CV.';

  @override
  String get b8Gain3Title => 'Réseau';

  @override
  String get b8Gain3Text =>
      'Rencontre d’autres bénévoles et des partenaires locaux.';

  @override
  String get commonLoading => 'Chargement…';

  @override
  String appStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'sent': 'Envoyée',
      'viewed': 'Vue',
      'accepted': 'Acceptée',
      'declined': 'Refusée',
      'other': 'Envoyée',
    });
    return '$_temp0';
  }

  @override
  String get appSeeContact => 'Voir le contact';

  @override
  String appSkillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count compétences',
      one: '1 compétence',
      zero: 'Aucune compétence',
    );
    return '$_temp0';
  }

  @override
  String get b9Title => 'Confirmer ta candidature';

  @override
  String get b9WhatIsSent => 'Ce qui sera envoyé';

  @override
  String get b9Profile => 'Ton profil';

  @override
  String get b9Slots => 'Dispos correspondantes';

  @override
  String get b9NoSlots => 'Aucune de tes dispos ne correspond à ces horaires.';

  @override
  String get b9Message => 'Petit mot (optionnel)';

  @override
  String get b9MessageHint => 'Ex. J’ai déjà travaillé en salle l’été dernier.';

  @override
  String get b9MessageContact =>
      'Retire le numéro ou le lien : les contacts sont partagés après acceptation.';

  @override
  String get b9Send => 'Confirmer et envoyer';

  @override
  String get b9NotOpen => 'Cette offre n’accepte plus de candidatures.';

  @override
  String get b9Full => 'Toutes les places sont déjà prises.';

  @override
  String get b9Already => 'Tu as déjà postulé à cette offre.';

  @override
  String get b9Incomplete =>
      'Termine ton profil (avec ton numéro) avant de postuler.';

  @override
  String get b9DoneTitle => 'Candidature envoyée !';

  @override
  String b9DoneText(String employer) {
    return '$employer a reçu ton profil. Suis sa réponse dans « Mes candidatures ».';
  }

  @override
  String get b9DoneSeeAll => 'Voir mes candidatures';

  @override
  String get b9DoneKeepLooking => 'Continuer à chercher';

  @override
  String get b10Title => 'Mes candidatures';

  @override
  String b10Active(int count) {
    return 'Actives ($count)';
  }

  @override
  String b10Past(int count) {
    return 'Passées ($count)';
  }

  @override
  String get b10EmptyTitle => 'Pas encore de candidature';

  @override
  String get b10EmptyText =>
      'Postule à une offre : elle apparaîtra ici avec la réponse de l’employeur.';

  @override
  String get b10EmptyAction => 'Voir les offres';

  @override
  String get b10EmptyPast => 'Tes candidatures terminées apparaîtront ici.';

  @override
  String get b10Offline => 'Hors ligne : voici tes candidatures déjà chargées.';

  @override
  String get c6Title => 'Candidats';

  @override
  String c6Count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count candidatures',
      one: '1 candidature',
      zero: 'Aucune candidature',
    );
    return '$_temp0';
  }

  @override
  String get c6SortMatch => 'Meilleure correspondance';

  @override
  String get c6SortRecent => 'Plus récents';

  @override
  String get c6New => 'Nouveau';

  @override
  String get c6SeeProfile => 'Voir le profil complet';

  @override
  String get c6EmptyTitle => 'Pas encore de candidat';

  @override
  String get c6EmptyText =>
      'Les étudiants qui postulent à tes annonces apparaîtront ici.';

  @override
  String get c7Title => 'Candidat';

  @override
  String c7For(String post) {
    return 'Pour « $post »';
  }

  @override
  String get c7Skills => 'Compétences';

  @override
  String get c7About => 'À propos';

  @override
  String get c7Accept => 'Accepter';

  @override
  String get c7Decline => 'Refuser';

  @override
  String c7AcceptTitle(String name) {
    return 'Accepter $name ?';
  }

  @override
  String get c7AcceptText =>
      'Vos numéros seront partagés pour vous mettre d’accord sur les détails.';

  @override
  String get c7DeclineTitle => 'Refuser cette candidature ?';

  @override
  String get c7DeclineText =>
      'Elle passera en « Refusée ». Ce choix est définitif.';

  @override
  String get c7Full => 'Toutes les places de cette annonce sont prises.';

  @override
  String get c7NotOpen =>
      'Cette annonce est pourvue ou fermée : tu ne peux plus accepter.';

  @override
  String get c7NotFound => 'Cette candidature n’existe plus.';

  @override
  String get c7Declined => 'Candidature refusée.';

  @override
  String get d3Title => 'Candidature acceptée !';

  @override
  String get d3TextStudent =>
      'Contacte l’employeur pour confirmer les détails.';

  @override
  String d3TextEmployer(String name) {
    return 'Contacte $name pour convenir des détails.';
  }

  @override
  String get d3Phone => 'Téléphone';

  @override
  String get d3WhatsApp => 'WhatsApp';

  @override
  String get d3Call => 'Appeler';

  @override
  String get d3Safety => 'Ne paie jamais pour obtenir un job.';

  @override
  String get d3Hidden => 'Le numéro n’est visible qu’après acceptation.';

  @override
  String get d3OpenFailed => 'Impossible d’ouvrir l’application.';

  @override
  String appStudies(String year, String field) {
    return '$year $field';
  }

  @override
  String appYearShort(String year) {
    String _temp0 = intl.Intl.selectLogic(year, {
      'l1': 'L1',
      'l2': 'L2',
      'l3': 'L3',
      'm1': 'M1',
      'm2': 'M2',
      'phd': 'Doctorat',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String c7Quote(String message) {
    return '« $message »';
  }

  @override
  String get c7AcceptConfirm => 'Oui, accepter';

  @override
  String get c7DeclineConfirm => 'Oui, refuser';

  @override
  String c6PostCount(String post, String count) {
    return '$post · $count';
  }

  @override
  String c6ForPost(String post, String ago) {
    return '$post · $ago';
  }

  @override
  String get d2Title => 'Réglages';

  @override
  String get d2Edit => 'Modifier';

  @override
  String get d2Preferences => 'Préférences';

  @override
  String get d2Language => 'Langue';

  @override
  String get d2EditProfile => 'Modifier le profil';

  @override
  String get d2Delete => 'Supprimer mon compte';

  @override
  String get d2DeleteTitle => 'Supprimer ton compte ?';

  @override
  String get d2DeleteTextStudent =>
      'Ton profil et tes candidatures seront effacés définitivement. C’est irréversible.';

  @override
  String get d2DeleteTextEmployer =>
      'Ton entreprise, tes annonces et leurs candidatures seront effacées définitivement. C’est irréversible.';

  @override
  String get d2DeleteConfirm => 'Oui, supprimer';

  @override
  String get d2ProfileIncomplete => 'Profil à compléter';

  @override
  String get d2ProfileUnavailable => 'Profil indisponible pour le moment';

  @override
  String d2Version(String version) {
    return 'DebrJournya · version $version';
  }

  @override
  String get linkExpired =>
      'Ce lien a expiré ou a déjà servi. Demandes-en un nouveau ou connecte-toi.';

  @override
  String get linkCancelled => 'Connexion annulée.';

  @override
  String get d2Account => 'Compte';

  @override
  String get d2Email => 'E-mail';

  @override
  String get d2Password => 'Mot de passe';

  @override
  String get d2SignedInWithGoogle => 'via Google';

  @override
  String get d2EmailChanged => 'Ton adresse e-mail a été modifiée.';

  @override
  String get d2PasswordChanged => 'Ton mot de passe a été modifié.';

  @override
  String get emailChangeTitle => 'Changer d’e-mail';

  @override
  String emailChangeCurrent(String email) {
    return 'Adresse actuelle : $email';
  }

  @override
  String get emailChangeLead =>
      'Entre ta nouvelle adresse et ton mot de passe actuel pour confirmer que c’est bien toi.';

  @override
  String get emailChangeNewLabel => 'Nouvelle adresse e-mail';

  @override
  String get authCurrentPasswordLabel => 'Mot de passe actuel';

  @override
  String get authSameEmail => 'C’est déjà ton adresse.';

  @override
  String get authWrongPassword => 'Mot de passe incorrect.';

  @override
  String get passwordChangeTitle => 'Changer le mot de passe';

  @override
  String get passwordChangeLead =>
      'Entre ton mot de passe actuel, puis le nouveau.';

  @override
  String get passwordChangeNewLabel => 'Nouveau mot de passe';

  @override
  String get codeTitleEmailChange => 'Confirme ta nouvelle adresse';

  @override
  String codePreviewHint(String code) {
    return 'Aperçu sans serveur : le code est $code.';
  }

  @override
  String get d5Help => 'Aide';

  @override
  String get d5Privacy => 'Confidentialité';

  @override
  String get d5Terms => 'CGU';

  @override
  String get d5TermsTitle => 'Conditions d’utilisation';

  @override
  String get d5Faq => 'Questions fréquentes';

  @override
  String get d5FaqFreeQ => 'Est-ce que l’application est gratuite ?';

  @override
  String get d5FaqFreeA =>
      'Oui, chercher et postuler est gratuit pour les étudiants. Les employeurs publient jusqu’à 3 annonces actives gratuitement.';

  @override
  String get d5FaqContactQ => 'Comment l’employeur me contacte ?';

  @override
  String get d5FaqContactA =>
      'Ton numéro reste caché. Quand un employeur accepte ta candidature, vous voyez chacun le numéro de l’autre et vous continuez par appel ou WhatsApp.';

  @override
  String get d5FaqCvQ => 'Mon CV est-il envoyé à un serveur ?';

  @override
  String get d5FaqCvA =>
      'Non. Ton CV est fabriqué sur ton téléphone à partir de ton profil. Quand tu postules, l’employeur voit les mêmes informations, sans ton numéro tant qu’il ne t’a pas accepté.';

  @override
  String get d5FaqDeleteQ => 'Comment supprimer mon compte ?';

  @override
  String get d5FaqDeleteA =>
      'Dans Réglages, touche « Supprimer mon compte ». Ton profil, tes candidatures et tes annonces sont effacés.';

  @override
  String get d5FaqMatchQ =>
      'Pourquoi certaines annonces ne sont pas dans « Pour toi » ?';

  @override
  String get d5FaqMatchA =>
      '« Pour toi » montre seulement les annonces qui tombent dans tes disponibilités. Mets à jour « Mes disponibilités » ou regarde « Tout ».';

  @override
  String get d5FaqPostsQ => 'Combien d’annonces puis-je publier ?';

  @override
  String get d5FaqPostsA =>
      'Trois annonces actives à la fois. Une annonce pourvue ou fermée libère une place.';

  @override
  String get d5Write => 'Nous écrire';

  @override
  String get d5Subject => 'Sujet';

  @override
  String get d5SubjectApplication => 'Problème avec une candidature';

  @override
  String get d5SubjectPost => 'Problème avec une annonce';

  @override
  String get d5SubjectAccount => 'Mon compte';

  @override
  String get d5SubjectBug => 'L’application ne marche pas';

  @override
  String get d5SubjectOther => 'Autre chose';

  @override
  String get d5Message => 'Message';

  @override
  String get d5MessageHint => 'Décris ton problème…';

  @override
  String get d5MessageTooShort => 'Écris au moins 10 caractères.';

  @override
  String get d5Send => 'Envoyer';

  @override
  String get d5Sent => 'Message envoyé. On te répond par e-mail.';

  @override
  String get d5TooMany =>
      'Tu as envoyé beaucoup de messages aujourd’hui. Réessaie demain.';

  @override
  String get d5SignInToWrite => 'Connecte-toi pour nous écrire.';

  @override
  String get d5Updated => 'Dernière mise à jour : 10 décembre 2026';

  @override
  String get d5PrivacyCollectT => 'Ce que nous gardons';

  @override
  String get d5PrivacyCollectB =>
      'Ton e-mail, ton profil (nom, université, filière, compétences, disponibilités, langues), ta commune, ton numéro de téléphone, tes candidatures et, pour les employeurs, l’entreprise et ses annonces. Jamais ta position exacte.';

  @override
  String get d5PrivacySeeT => 'Qui voit quoi';

  @override
  String get d5PrivacySeeB =>
      'Un employeur voit ton profil seulement si tu postules à son annonce. Ton numéro n’est montré qu’après l’acceptation, et ta commune jamais plus précisément. Les adresses des employeurs sont publiques.';

  @override
  String get d5PrivacyCvT => 'Ton CV';

  @override
  String get d5PrivacyCvB =>
      'Le PDF est fabriqué sur ton téléphone. Il ne part que si tu choisis de le partager.';

  @override
  String get d5PrivacyWhereT => 'Où et combien de temps';

  @override
  String get d5PrivacyWhereB =>
      'Les données sont hébergées par Supabase (Union européenne) et gardées tant que ton compte existe. Les notifications passent par Firebase (Google), qui ne reçoit que le type de notification et le titre de l’annonce.';

  @override
  String get d5PrivacyNoAdsT => 'Pas de publicité ciblée';

  @override
  String get d5PrivacyNoAdsB =>
      'Nous ne vendons pas tes données. Nos statistiques ne comptent que des nombres et des durées, jamais des noms, des numéros ou le contenu d’un CV.';

  @override
  String get d5PrivacyRightsT => 'Tes droits (loi 18-07)';

  @override
  String get d5PrivacyRightsB =>
      'Tu peux voir et corriger tes informations dans l’app, et supprimer ton compte à tout moment dans Réglages : tout est effacé. Pour toute question, écris-nous depuis l’onglet Aide. Tu peux aussi saisir l’ANPDP.';

  @override
  String get d5TermsServiceT => 'Le service';

  @override
  String get d5TermsServiceB =>
      'DebrJournya met en relation des étudiants et des employeurs. Nous ne sommes pas l’employeur : nous ne versons aucun salaire et ne fixons pas les conditions de travail.';

  @override
  String get d5TermsAccountT => 'Ton compte';

  @override
  String get d5TermsAccountB =>
      'Un compte par personne, avec des informations exactes. Un compte est soit étudiant, soit employeur. Tu es responsable de ce qui est fait avec ton compte.';

  @override
  String get d5TermsPostsT => 'Les annonces';

  @override
  String get d5TermsPostsB =>
      'Une annonce décrit un vrai travail, avec sa rémunération. Le bénévolat non rémunéré est réservé aux événements d’employeurs vérifiés. Un compte gratuit a au plus 3 annonces actives.';

  @override
  String get d5TermsRespectT => 'Le respect';

  @override
  String get d5TermsRespectB =>
      'Pas de numéro, d’e-mail ou de lien avant l’acceptation, pas de contenu offensant ou trompeur. Un contenu signalé par 3 personnes est masqué en attendant notre vérification.';

  @override
  String get d5TermsShiftsT => 'Les missions';

  @override
  String get d5TermsShiftsB =>
      'Une candidature acceptée est un engagement. Après deux absences sans prévenir, les candidatures sont suspendues 30 jours.';

  @override
  String get d5TermsLawT => 'Responsabilités';

  @override
  String get d5TermsLawB =>
      'L’accord de travail est conclu entre l’étudiant et l’employeur, selon le droit algérien. Nous pouvons suspendre un compte qui ne respecte pas ces conditions. Si elles changent, l’app te le dira.';

  @override
  String get d2Help => 'Aide';

  @override
  String get d2About => 'À propos';

  @override
  String get c3EditTitle => 'Modifier l’annonce';

  @override
  String get c3KindLocked => 'Le type d’une annonce publiée ne change pas.';

  @override
  String get c3LockedAfterAccept =>
      'Quelqu’un est déjà accepté : les dates, les horaires et la rémunération ne changent plus.';

  @override
  String c3PlacesBelowAccepted(int count) {
    return 'Déjà $count acceptés : garde au moins $count places.';
  }

  @override
  String get c3EditClosed =>
      'Cette annonce est clôturée : elle ne peut plus changer.';

  @override
  String get c5Edit => 'Modifier';

  @override
  String get c5Saved => 'Annonce mise à jour.';

  @override
  String get cvTitle => 'Mon CV';

  @override
  String get cvComplete => 'Ton CV est complet';

  @override
  String get cvAlmost => 'Ton CV est presque complet';

  @override
  String get cvStarting => 'Ton CV prend forme';

  @override
  String get cvHintInterests => 'Ajoute tes certificats pour l’améliorer.';

  @override
  String get cvHintExperience => 'Ajoute une expérience pour l’améliorer.';

  @override
  String get cvHintSkills => 'Ajoute tes compétences pour l’améliorer.';

  @override
  String get cvHintDone => 'Exporte-le et partage-le quand tu veux.';

  @override
  String cvPercent(int percent) {
    return '$percent %';
  }

  @override
  String get cvCreate => 'Créer mon CV';

  @override
  String get cvMyInfo => 'Mes infos';

  @override
  String get cvAutoFilled => 'Rempli automatiquement';

  @override
  String get cvItemPersonal => 'Infos personnelles';

  @override
  String cvItemEducation(String school) {
    return 'Formation · $school';
  }

  @override
  String get cvItemEducationEmpty => 'Formation';

  @override
  String cvItemExperiences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expériences via DebrJournya',
      one: '1 expérience via DebrJournya',
      zero: 'Expériences',
    );
    return '$_temp0';
  }

  @override
  String cvItemSkills(int skills, int languages) {
    return '$skills compétences · $languages langues';
  }

  @override
  String get cvItemInterests => 'Certificats et centres d’intérêt';

  @override
  String get cvAdd => 'Ajouter';

  @override
  String get cvNeedsProfile => 'Complète ton profil pour créer ton CV.';

  @override
  String get cvCompleteProfile => 'Compléter mon profil';

  @override
  String get cvPreviewTitle => 'Aperçu du CV';

  @override
  String get cvSaved => 'Enregistré';

  @override
  String get cvTapToEdit => 'Touche une section pour la modifier.';

  @override
  String get cvExport => 'Exporter';

  @override
  String get cvLanguage => 'Langue du CV';

  @override
  String get cvSectionProfile => 'Profil';

  @override
  String get cvSectionEducation => 'Formation';

  @override
  String get cvSectionExperience => 'Expérience';

  @override
  String get cvSectionVolunteering => 'Bénévolat';

  @override
  String get cvSectionSkills => 'Compétences et langues';

  @override
  String get cvViaApp => 'via DebrJournya';

  @override
  String cvSince(String date) {
    return 'depuis $date';
  }

  @override
  String get cvOngoing => 'en cours';

  @override
  String get cvEmptySection => 'Rien pour l’instant.';

  @override
  String get cvEditSummary => 'Ton profil en quelques mots';

  @override
  String get cvEditInterests => 'Certificats et centres d’intérêt';

  @override
  String get cvInterestsHint => 'Permis B, secourisme, photo, football…';

  @override
  String get cvEditExperiences => 'Tes autres expériences';

  @override
  String get cvExperiencesNote =>
      'Celles trouvées via DebrJournya s’ajoutent toutes seules.';

  @override
  String get cvExpTitle => 'Intitulé';

  @override
  String get cvExpTitleHint => 'Soutien scolaire en maths';

  @override
  String get cvExpPlace => 'Où';

  @override
  String get cvExpPlaceHint => 'Cours particuliers';

  @override
  String get cvExpPeriod => 'Quand';

  @override
  String get cvExpPeriodHint => '2024 – 2026';

  @override
  String get cvExpVolunteer => 'Bénévolat';

  @override
  String get cvExpAdd => 'Ajouter cette expérience';

  @override
  String cvExpRemove(String title) {
    return 'Retirer $title';
  }

  @override
  String get cvEditFromProfile => 'Ces infos viennent de ton profil.';

  @override
  String get cvOpenProfile => 'Modifier mon profil';

  @override
  String get cvReady => 'Ton CV est prêt';

  @override
  String get cvMaking => 'Création du PDF…';

  @override
  String cvFileInfo(String name, int pages, int size) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return '$name · $_temp0 · $size Ko';
  }

  @override
  String get cvShare => 'Partager';

  @override
  String get cvShareText =>
      'Envoie-le par WhatsApp ou e-mail, ou enregistre-le dans Fichiers.';

  @override
  String get cvDefault => 'CV par défaut';

  @override
  String get cvDefaultText => 'Joint automatiquement à tes candidatures.';

  @override
  String get cvOnPhone =>
      'Généré sur ton téléphone. Tes données ne sont pas envoyées pour créer le PDF.';

  @override
  String get cvFailed => 'Le PDF n’a pas pu être créé. Réessaie.';

  @override
  String get cvRetry => 'Réessayer';

  @override
  String get cvAttached => 'CV joint';

  @override
  String get cvNameFr => 'CV · Français';

  @override
  String get cvNameAr => 'CV · Arabe';

  @override
  String get b9CvText => 'Sans ton numéro ni ton e-mail · par défaut';

  @override
  String get b9CvTextPlain => 'Sans ton numéro ni ton e-mail';

  @override
  String get b9CvNone => 'Ne pas joindre de CV';

  @override
  String get b9CvNoneText => 'L’employeur verra seulement ton profil.';

  @override
  String get c7CvInfo => 'Coordonnées partagées après acceptation';

  @override
  String get c7CvView => 'Voir';

  @override
  String c7CvTitle(String name) {
    return 'CV de $name';
  }

  @override
  String navApplicationsNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles réponses',
      one: '1 nouvelle réponse',
    );
    return '$_temp0';
  }

  @override
  String get cvFileSection => 'Ton propre CV (PDF)';

  @override
  String get cvFileEmptyTitle => 'Importer mon CV';

  @override
  String get cvFileEmptyText =>
      'Tu as déjà un CV ? Ajoute-le en PDF (5 Mo max) pour le joindre à tes candidatures.';

  @override
  String get cvFileImport => 'Importer un PDF';

  @override
  String get cvFileReplace => 'Remplacer';

  @override
  String get cvFileRemove => 'Supprimer';

  @override
  String get cvFileReady => 'PDF importé, prêt à joindre à tes candidatures.';

  @override
  String get cvFileWarning =>
      'L’employeur voit ce fichier tel quel, coordonnées comprises.';

  @override
  String get cvFileUploaded => 'CV importé.';

  @override
  String get cvFileRemoved => 'CV importé supprimé.';

  @override
  String get cvFileTooBig => 'Ce fichier dépasse 5 Mo.';

  @override
  String get cvFileNotPdf => 'Choisis un fichier PDF.';

  @override
  String cvFileShareName(String name) {
    return 'CV $name.pdf';
  }

  @override
  String get cvNameFile => 'CV importé (PDF)';

  @override
  String get b9CvFileTitle => 'Mon CV importé';

  @override
  String b9CvFileText(String name) {
    return '$name · envoyé tel quel';
  }

  @override
  String get c7CvFileInfo => 'Fichier PDF envoyé par l’étudiant';

  @override
  String get c7CvFileText =>
      'L’étudiant a joint son propre CV en PDF. Ouvre-le pour le lire, l’enregistrer ou l’imprimer.';

  @override
  String get c7CvFileOpen => 'Ouvrir le PDF';

  @override
  String get c7CvOpenFailed => 'Ce CV n’est plus disponible.';

  @override
  String get c5Suggested => 'Candidats suggérés';

  @override
  String c5SuggestedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étudiants disponibles qui correspondent',
      one: '1 étudiant disponible qui correspond',
      zero: 'Aucun étudiant disponible pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String get c5SuggestedLoading => 'Étudiants disponibles près de toi';

  @override
  String get c8Title => 'Suggestions';

  @override
  String get c8Lead =>
      'Étudiants libres sur tes créneaux, à moins de 30 km, classés par correspondance.';

  @override
  String get c8Invite => 'Inviter à postuler';

  @override
  String get c8Invited => 'Invitation envoyée';

  @override
  String c8InviteSent(String name) {
    return 'Invitation envoyée à $name.';
  }

  @override
  String c8Free(String slots) {
    return 'Libre $slots';
  }

  @override
  String get c8EmptyTitle => 'Pas encore de suggestion';

  @override
  String get c8EmptyText =>
      'Aucun étudiant libre sur ces créneaux à moins de 30 km pour l’instant. Ton annonce reste visible dans le fil.';

  @override
  String get d2Visible => 'Visible par les employeurs';

  @override
  String get d2VisibleText => 'Ils peuvent t’inviter à postuler';

  @override
  String b10InvitedBy(String employer) {
    return '$employer t’invite à postuler';
  }

  @override
  String get b10InvitationSee => 'Voir l’offre';
}
