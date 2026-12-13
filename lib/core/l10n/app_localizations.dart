import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr'),
  ];

  /// Brand name. Never translated; always written in Latin letters.
  ///
  /// In fr, this message translates to:
  /// **'DebrJournya'**
  String get appName;

  /// Brand tagline under the wordmark on the splash screen (A1).
  ///
  /// In fr, this message translates to:
  /// **'Le job qui s’adapte à ton emploi du temps'**
  String get splashTagline;

  /// Screen-reader label for the animated briefcase mascot.
  ///
  /// In fr, this message translates to:
  /// **'Jobby, la mascotte'**
  String get mascotLabel;

  /// Screen-reader label for the three animated loading dots.
  ///
  /// In fr, this message translates to:
  /// **'Chargement'**
  String get loadingLabel;

  /// Placeholder for a screen that is not built yet.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt disponible'**
  String get commonComingSoon;

  /// A3 title. Shown in BOTH languages at once (each line read from its own locale).
  ///
  /// In fr, this message translates to:
  /// **'Choisis ta langue'**
  String get languageTitle;

  /// A3 intro under the titles, in the current app language.
  ///
  /// In fr, this message translates to:
  /// **'Tu pourras la changer à tout moment dans les réglages.'**
  String get languageLead;

  /// A3 card tile: short mark of this language (Latin 'FR', Arabic letter 'ع').
  ///
  /// In fr, this message translates to:
  /// **'FR'**
  String get languageTileLabel;

  /// A3 card title: this language's own name.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageName;

  /// A3 card text, written in this language.
  ///
  /// In fr, this message translates to:
  /// **'Toute l’application en français.'**
  String get languageDescription;

  /// A2 header action: skip the slides.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get onboardingSkip;

  /// A2 button on slides 1–2.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get onboardingNext;

  /// A2 button on the last slide.
  ///
  /// In fr, this message translates to:
  /// **'Commencer'**
  String get onboardingStart;

  /// A2 slide 1 title.
  ///
  /// In fr, this message translates to:
  /// **'Trouve un job flexible'**
  String get onboarding1Title;

  /// A2 slide 1 text.
  ///
  /// In fr, this message translates to:
  /// **'Missions, jobs et événements près de chez toi, qui respectent tes cours.'**
  String get onboarding1Lead;

  /// A2 slide 2 title.
  ///
  /// In fr, this message translates to:
  /// **'Remplis tes créneaux, vite'**
  String get onboarding2Title;

  /// A2 slide 2 text.
  ///
  /// In fr, this message translates to:
  /// **'Indique tes disponibilités une fois. On te propose ce qui colle.'**
  String get onboarding2Lead;

  /// A2 slide 3 title.
  ///
  /// In fr, this message translates to:
  /// **'Construis ton CV'**
  String get onboarding3Title;

  /// A2 slide 3 text.
  ///
  /// In fr, this message translates to:
  /// **'Chaque mission terminée s’ajoute à ton CV, prêt à envoyer.'**
  String get onboarding3Lead;

  /// Screen-reader label of the A2 page dots.
  ///
  /// In fr, this message translates to:
  /// **'Page {current} sur {total}'**
  String onboardingProgress(int current, int total);

  /// Back button (screen readers, tooltip).
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get commonBack;

  /// Banner shown when the device is offline.
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion. Réessaie dans un instant.'**
  String get commonNoConnection;

  /// Sign-out action.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get commonSignOut;

  /// Shown when the server rate-limits SMS codes.
  ///
  /// In fr, this message translates to:
  /// **'Trop de demandes. Réessaie dans quelques minutes.'**
  String get commonTooManyRequests;

  /// A6 title, first line.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue !'**
  String get roleTitle1;

  /// A6 title, second line.
  ///
  /// In fr, this message translates to:
  /// **'Que viens-tu faire ici ?'**
  String get roleTitle2;

  /// A6 text under the title.
  ///
  /// In fr, this message translates to:
  /// **'Tu pourras ajouter l’autre rôle plus tard.'**
  String get roleLead;

  /// A6 student card title.
  ///
  /// In fr, this message translates to:
  /// **'Je cherche du travail'**
  String get roleStudentTitle;

  /// A6 student card text.
  ///
  /// In fr, this message translates to:
  /// **'Jobs, missions et bénévolat qui respectent ton emploi du temps.'**
  String get roleStudentText;

  /// A6 employer card title.
  ///
  /// In fr, this message translates to:
  /// **'Je recrute'**
  String get roleEmployerTitle;

  /// A6 employer card text.
  ///
  /// In fr, this message translates to:
  /// **'Publie une annonce et trouve des étudiants disponibles en quelques minutes.'**
  String get roleEmployerText;

  /// Shown when the server fails for an unexpected reason.
  ///
  /// In fr, this message translates to:
  /// **'Un problème est survenu. Réessaie dans un instant.'**
  String get commonUnexpectedError;

  /// E-mail field label.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get authEmailLabel;

  /// E-mail field placeholder.
  ///
  /// In fr, this message translates to:
  /// **'toi@exemple.com'**
  String get authEmailHint;

  /// Password field label.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get authPasswordLabel;

  /// Hint under a new password.
  ///
  /// In fr, this message translates to:
  /// **'8 caractères minimum.'**
  String get authPasswordHelper;

  /// Eye button (screen readers).
  ///
  /// In fr, this message translates to:
  /// **'Afficher le mot de passe'**
  String get authShowPassword;

  /// Eye button (screen readers).
  ///
  /// In fr, this message translates to:
  /// **'Masquer le mot de passe'**
  String get authHidePassword;

  /// Divider between e-mail sign-in and social buttons.
  ///
  /// In fr, this message translates to:
  /// **'ou'**
  String get authOr;

  /// Google sign-in button.
  ///
  /// In fr, this message translates to:
  /// **'Continuer avec Google'**
  String get authWithGoogle;

  /// Facebook sign-in button.
  ///
  /// In fr, this message translates to:
  /// **'Continuer avec Facebook'**
  String get authWithFacebook;

  /// E-mail field error.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide.'**
  String get authInvalidEmail;

  /// Password field error.
  ///
  /// In fr, this message translates to:
  /// **'8 caractères minimum.'**
  String get authPasswordTooShort;

  /// Sign-in error.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou mot de passe incorrect.'**
  String get authWrongCredentials;

  /// Sign-up error.
  ///
  /// In fr, this message translates to:
  /// **'Un compte existe déjà avec cette adresse. Connecte-toi.'**
  String get authEmailTaken;

  /// Sign-in title.
  ///
  /// In fr, this message translates to:
  /// **'Content de te revoir'**
  String get signInTitle;

  /// Sign-in text under the title.
  ///
  /// In fr, this message translates to:
  /// **'Connecte-toi pour retrouver tes offres et tes candidatures.'**
  String get signInLead;

  /// Sign-in link to password recovery.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get signInForgot;

  /// Sign-in main button.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signInButton;

  /// Sign-in footer; contains signInCreateLink word for word.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de compte ? Créer un compte'**
  String get signInNoAccount;

  /// Link inside signInNoAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get signInCreateLink;

  /// Sign-up title.
  ///
  /// In fr, this message translates to:
  /// **'Crée ton compte'**
  String get signUpTitle;

  /// Sign-up text under the title.
  ///
  /// In fr, this message translates to:
  /// **'Un e-mail et un mot de passe suffisent. On t’envoie un code pour vérifier ton adresse.'**
  String get signUpLead;

  /// Sign-up main button.
  ///
  /// In fr, this message translates to:
  /// **'Créer mon compte'**
  String get signUpButton;

  /// Sign-up footer; contains signUpSignInLink word for word.
  ///
  /// In fr, this message translates to:
  /// **'Déjà un compte ? Se connecter'**
  String get signUpHaveAccount;

  /// Link inside signUpHaveAccount.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signUpSignInLink;

  /// Password recovery title.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié'**
  String get forgotTitle;

  /// Password recovery text.
  ///
  /// In fr, this message translates to:
  /// **'Entre ton e-mail : on t’envoie un lien pour choisir un nouveau mot de passe.'**
  String get forgotLead;

  /// Password recovery button.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le lien'**
  String get forgotButton;

  /// Sign-up consent checkbox text; contains authTerms and authPrivacy word for word.
  ///
  /// In fr, this message translates to:
  /// **'J’accepte les conditions d’utilisation et la politique de confidentialité.'**
  String get authConsent;

  /// Consent link (must appear inside authConsent).
  ///
  /// In fr, this message translates to:
  /// **'conditions d’utilisation'**
  String get authTerms;

  /// Consent link (must appear inside authConsent).
  ///
  /// In fr, this message translates to:
  /// **'politique de confidentialité'**
  String get authPrivacy;

  /// An amount of money in dinars; amount is already grouped (1 500).
  ///
  /// In fr, this message translates to:
  /// **'{amount} DA'**
  String commonAmount(String amount);

  /// Pay unit after an amount (1 500 DA / service). service = one shift.
  ///
  /// In fr, this message translates to:
  /// **'{unit, select, hour{/ h} day{/ jour} service{/ service} other{/ mois}}'**
  String fmtPerUnit(String unit);

  /// Weekday inside a schedule text (Sam. & dim. · 8h–14h). Lower case; the first word is capitalised in code.
  ///
  /// In fr, this message translates to:
  /// **'{day, select, mon{lun.} tue{mar.} wed{mer.} thu{jeu.} fri{ven.} sat{sam.} other{dim.}}'**
  String fmtDayShort(String day);

  /// Weekday on a day chip (C3) and in the availability grid. Short.
  ///
  /// In fr, this message translates to:
  /// **'{day, select, mon{Lun} tue{Mar} wed{Mer} thu{Jeu} fri{Ven} sat{Sam} other{Dim}}'**
  String fmtDayChip(String day);

  /// Month in a date (12 nov.). Arabic uses the Algerian month names.
  ///
  /// In fr, this message translates to:
  /// **'{month, select, m1{janv.} m2{févr.} m3{mars} m4{avr.} m5{mai} m6{juin} m7{juil.} m8{août} m9{sept.} m10{oct.} m11{nov.} other{déc.}}'**
  String fmtMonth(String month);

  /// Two items joined (Sam. & dim.).
  ///
  /// In fr, this message translates to:
  /// **'{first} & {second}'**
  String fmtTwo(String first, String second);

  /// Three or more items: the first ones (joined with fmtListSeparator) and the last one.
  ///
  /// In fr, this message translates to:
  /// **'{items} & {last}'**
  String fmtList(String items, String last);

  /// Separator between list items (Lun., mer. & ven.).
  ///
  /// In fr, this message translates to:
  /// **', '**
  String get fmtListSeparator;

  /// Three or more consecutive weekdays (Dim.–jeu.).
  ///
  /// In fr, this message translates to:
  /// **'{first}–{last}'**
  String fmtDayRange(String first, String last);

  /// Schedule that happens on all seven days.
  ///
  /// In fr, this message translates to:
  /// **'Tous les jours'**
  String get fmtEveryDay;

  /// A time on the hour (8h).
  ///
  /// In fr, this message translates to:
  /// **'{hour}h'**
  String fmtHour(String hour);

  /// A time with minutes (8h30); minute has two digits.
  ///
  /// In fr, this message translates to:
  /// **'{hour}h{minute}'**
  String fmtHourMinute(String hour, String minute);

  /// Start and end time (8h–14h). The end may be the next morning.
  ///
  /// In fr, this message translates to:
  /// **'{start}–{end}'**
  String fmtTimeRange(String start, String end);

  /// Day of month and month (12 nov.).
  ///
  /// In fr, this message translates to:
  /// **'{day} {month}'**
  String fmtDate(String day, String month);

  /// Weekday then date for a single-date post (Sam. 12 déc.).
  ///
  /// In fr, this message translates to:
  /// **'{weekday} {date}'**
  String fmtWeekdayDate(String weekday, String date);

  /// Dates in one month (12–14 nov.).
  ///
  /// In fr, this message translates to:
  /// **'{from}–{to} {month}'**
  String fmtDateRangeSameMonth(String from, String to, String month);

  /// Dates across two months (28 nov. – 2 déc.).
  ///
  /// In fr, this message translates to:
  /// **'{from} – {to}'**
  String fmtDateRange(String from, String to);

  /// A distance in whole kilometres.
  ///
  /// In fr, this message translates to:
  /// **'{km} km'**
  String fmtKm(String km);

  /// A distance under one kilometre.
  ///
  /// In fr, this message translates to:
  /// **'< 1 km'**
  String get fmtUnderOneKm;

  /// Time ago: less than a minute.
  ///
  /// In fr, this message translates to:
  /// **'à l’instant'**
  String get fmtAgoNow;

  /// Time ago in minutes.
  ///
  /// In fr, this message translates to:
  /// **'il y a {n} min'**
  String fmtAgoMinutes(int n);

  /// Time ago in hours.
  ///
  /// In fr, this message translates to:
  /// **'il y a {n} h'**
  String fmtAgoHours(int n);

  /// Time ago: the day before today.
  ///
  /// In fr, this message translates to:
  /// **'hier'**
  String get fmtYesterday;

  /// Time ago in days (2 to 29).
  ///
  /// In fr, this message translates to:
  /// **'il y a {n} j'**
  String fmtAgoDays(int n);

  /// Setup step indicator (B1–B3).
  ///
  /// In fr, this message translates to:
  /// **'Étape {step} sur {total}'**
  String commonStepOf(int step, int total);

  /// Placeholder of a search box in a picker.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher…'**
  String get commonSearchHint;

  /// Picker row that adds what the user typed when the list lacks it.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter « {text} »'**
  String commonAddCustom(String text);

  /// A search found nothing.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get commonNoResult;

  /// Placeholder of an empty pick-from-a-list field.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get commonChoose;

  /// Counter under a text area.
  ///
  /// In fr, this message translates to:
  /// **'{count} / {max} caractères'**
  String commonCharCount(int count, int max);

  /// Small counter pill (5 / 10 skills).
  ///
  /// In fr, this message translates to:
  /// **'{count} / {max}'**
  String commonCountOf(int count, int max);

  /// Main button that goes to the next step.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get commonContinue;

  /// Main button that saves changes.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get commonSave;

  /// Top-bar action that skips the profile setup (B1).
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get commonLater;

  /// Screen-reader label of a removable chip.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {item}'**
  String commonRemove(String item);

  /// Label of the phone field (B1, C1).
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get commonPhoneLabel;

  /// Phone field error.
  ///
  /// In fr, this message translates to:
  /// **'Numéro invalide : 9 chiffres commençant par 5, 6 ou 7.'**
  String get commonPhoneInvalid;

  /// Error when free text contains a phone number, e-mail, link or @handle.
  ///
  /// In fr, this message translates to:
  /// **'Pas de numéro, d’e-mail ni de lien ici : les contacts sont partagés après acceptation.'**
  String get commonContactNotAllowed;

  /// Error under an empty pick-from-a-list field.
  ///
  /// In fr, this message translates to:
  /// **'Choisis une option.'**
  String get commonPickRequired;

  /// A part of the day: morning 8h–12h, afternoon 12h–17h, evening 17h–22h, night 22h–6h.
  ///
  /// In fr, this message translates to:
  /// **'{slot, select, morning{Matin} afternoon{Après-midi} evening{Soir} other{Nuit}}'**
  String commonSlot(String slot);

  /// B1 title.
  ///
  /// In fr, this message translates to:
  /// **'Ton profil'**
  String get b1Title;

  /// B1 name field.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get b1Name;

  /// B1 error when the name is empty or too short.
  ///
  /// In fr, this message translates to:
  /// **'Écris ton prénom et ton nom.'**
  String get b1NameError;

  /// B1 hint under the phone field.
  ///
  /// In fr, this message translates to:
  /// **'Visible seulement par les employeurs qui t’acceptent.'**
  String get b1PhoneHelper;

  /// B1 university field.
  ///
  /// In fr, this message translates to:
  /// **'Université'**
  String get b1University;

  /// B1 university picker title.
  ///
  /// In fr, this message translates to:
  /// **'Ton université'**
  String get b1UniversityPick;

  /// B1 university picker search box.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une université…'**
  String get b1UniversityHint;

  /// B1 field-of-study field.
  ///
  /// In fr, this message translates to:
  /// **'Filière'**
  String get b1Field;

  /// B1 field-of-study picker title.
  ///
  /// In fr, this message translates to:
  /// **'Ta filière'**
  String get b1FieldPick;

  /// B1 field-of-study picker search box.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une filière…'**
  String get b1FieldHint;

  /// B1 study-year field.
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get b1Year;

  /// B1 study-year picker title.
  ///
  /// In fr, this message translates to:
  /// **'Ton année d’études'**
  String get b1YearPick;

  /// B1 commune field (one searchable list of communes).
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get b1City;

  /// Commune picker title.
  ///
  /// In fr, this message translates to:
  /// **'Ta commune'**
  String get b1CityPick;

  /// Commune picker search box.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une commune…'**
  String get b1CityHint;

  /// Commune picker before anything is typed.
  ///
  /// In fr, this message translates to:
  /// **'Tape le nom de ta commune ou de ta wilaya.'**
  String get b1CityEmpty;

  /// B1 spoken languages chips.
  ///
  /// In fr, this message translates to:
  /// **'Langues'**
  String get b1Languages;

  /// B1 short bio (160 characters).
  ///
  /// In fr, this message translates to:
  /// **'Bio courte'**
  String get b1Bio;

  /// B1 bio placeholder. Neutral French wording.
  ///
  /// In fr, this message translates to:
  /// **'Ex. M1 informatique, dispo surtout le week-end.'**
  String get b1BioHint;

  /// B2 title.
  ///
  /// In fr, this message translates to:
  /// **'Tes compétences'**
  String get b2Title;

  /// B2 lead next to the counter.
  ///
  /// In fr, this message translates to:
  /// **'Choisis jusqu’à 10 compétences.'**
  String get b2Lead;

  /// B2 search field label.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une compétence'**
  String get b2Search;

  /// B2 search field placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. caisse, Excel, animation…'**
  String get b2SearchHint;

  /// B2 dashed button that adds a custom skill.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter ma propre compétence'**
  String get b2AddOwn;

  /// B2 custom-skill sheet title and field label.
  ///
  /// In fr, this message translates to:
  /// **'Ta compétence'**
  String get b2AddOwnTitle;

  /// B2 custom-skill placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Photoshop, couture…'**
  String get b2AddOwnHint;

  /// B2 custom-skill sheet button.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get b2AddOwnButton;

  /// B2 notice when an 11th skill is picked.
  ///
  /// In fr, this message translates to:
  /// **'Tu as déjà 10 compétences. Retires-en une pour en choisir une autre.'**
  String get b2Max;

  /// B2 custom skill too short.
  ///
  /// In fr, this message translates to:
  /// **'Écris au moins 2 caractères.'**
  String get b2TooShort;

  /// B2 when the search finds nothing.
  ///
  /// In fr, this message translates to:
  /// **'Aucune compétence ne correspond. Ajoute la tienne ci-dessous.'**
  String get b2NoMatch;

  /// B3 title.
  ///
  /// In fr, this message translates to:
  /// **'Tes préférences'**
  String get b3Title;

  /// B3 lead.
  ///
  /// In fr, this message translates to:
  /// **'Dis-nous comment tu veux travailler. On met en avant les offres qui te correspondent.'**
  String get b3Lead;

  /// B3 section label (shown upper case).
  ///
  /// In fr, this message translates to:
  /// **'Type de travail'**
  String get b3WorkType;

  /// B3 work type.
  ///
  /// In fr, this message translates to:
  /// **'Temps partiel'**
  String get b3PartTime;

  /// B3 work type description.
  ///
  /// In fr, this message translates to:
  /// **'Quelques heures par semaine, compatible avec les cours'**
  String get b3PartTimeText;

  /// B3 work type.
  ///
  /// In fr, this message translates to:
  /// **'Temps plein'**
  String get b3FullTime;

  /// B3 work type description.
  ///
  /// In fr, this message translates to:
  /// **'Pendant les vacances ou après les études'**
  String get b3FullTimeText;

  /// B3 work type.
  ///
  /// In fr, this message translates to:
  /// **'Avec contrat'**
  String get b3Contract;

  /// B3 work type description.
  ///
  /// In fr, this message translates to:
  /// **'CDD ou contrat de mission déclaré'**
  String get b3ContractText;

  /// B3 section label (shown upper case). The 4 moments fill all 7 days of the availability grid.
  ///
  /// In fr, this message translates to:
  /// **'Moments préférés'**
  String get b3Moments;

  /// B3 link to the availability grid.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster jour par jour'**
  String get b3AdjustDays;

  /// B3 summary when the grid was edited day by day.
  ///
  /// In fr, this message translates to:
  /// **'horaires ajustés jour par jour'**
  String get b3CustomDays;

  /// B3 summary box, bold start.
  ///
  /// In fr, this message translates to:
  /// **'Ton choix :'**
  String get b3Summary;

  /// B3 when no moment is selected.
  ///
  /// In fr, this message translates to:
  /// **'Choisis au moins un moment pour voir des offres « Pour toi ».'**
  String get b3MomentsRequired;

  /// B3 main button (first setup).
  ///
  /// In fr, this message translates to:
  /// **'Terminer et voir les offres'**
  String get b3Finish;

  /// Weekly availability grid screen title (7 days × 4 moments).
  ///
  /// In fr, this message translates to:
  /// **'Mes disponibilités'**
  String get availTitle;

  /// Availability grid lead.
  ///
  /// In fr, this message translates to:
  /// **'Touche une case pour dire quand tu es libre. Les offres « Pour toi » en dépendent.'**
  String get availLead;

  /// Screen-reader label of one grid cell.
  ///
  /// In fr, this message translates to:
  /// **'{day}, {slot}'**
  String availCell(String day, String slot);

  /// Availability grid saved empty.
  ///
  /// In fr, this message translates to:
  /// **'Choisis au moins une case.'**
  String get availEmpty;

  /// Availability grid saved.
  ///
  /// In fr, this message translates to:
  /// **'Disponibilités enregistrées.'**
  String get availSaved;

  /// Button that repeats a failed load.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get commonRetry;

  /// C1 title: the employer's business profile.
  ///
  /// In fr, this message translates to:
  /// **'Ton entreprise'**
  String get c1Title;

  /// C1 field label: business name.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l’établissement'**
  String get c1Name;

  /// C1 error: business name missing or too short.
  ///
  /// In fr, this message translates to:
  /// **'Écris le nom de ton établissement (2 caractères au moins).'**
  String get c1NameError;

  /// C1 field label: kind of business.
  ///
  /// In fr, this message translates to:
  /// **'Type d’activité'**
  String get c1Activity;

  /// C1 activity picker title.
  ///
  /// In fr, this message translates to:
  /// **'Choisis ton activité'**
  String get c1ActivityPick;

  /// C1 field label: wilaya (province).
  ///
  /// In fr, this message translates to:
  /// **'Wilaya'**
  String get c1Wilaya;

  /// C1 wilaya picker title.
  ///
  /// In fr, this message translates to:
  /// **'Choisis ta wilaya'**
  String get c1WilayaPick;

  /// C1 wilaya picker search hint.
  ///
  /// In fr, this message translates to:
  /// **'Nom ou numéro de la wilaya'**
  String get c1WilayaHint;

  /// C1 field label: commune (municipality).
  ///
  /// In fr, this message translates to:
  /// **'Commune'**
  String get c1Commune;

  /// C1 commune picker title.
  ///
  /// In fr, this message translates to:
  /// **'Choisis ta commune'**
  String get c1CommunePick;

  /// C1 commune picker search hint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une commune'**
  String get c1CommuneHint;

  /// C1 error: commune tapped before choosing a wilaya.
  ///
  /// In fr, this message translates to:
  /// **'Choisis d’abord la wilaya.'**
  String get c1CommuneFirst;

  /// C1 field label: exact address of the business.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get c1Address;

  /// C1 address placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. 12 rue de la République'**
  String get c1AddressHint;

  /// C1 error: address missing or too short.
  ///
  /// In fr, this message translates to:
  /// **'Écris l’adresse où les étudiants viendront travailler.'**
  String get c1AddressError;

  /// C1 field label: contact phone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone de contact'**
  String get c1Phone;

  /// C1 helper under the phone: who sees it.
  ///
  /// In fr, this message translates to:
  /// **'Partagé seulement avec les candidats acceptés.'**
  String get c1PhoneHelper;

  /// C1 field label: short description of the business.
  ///
  /// In fr, this message translates to:
  /// **'Courte description'**
  String get c1Description;

  /// C1 description placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Ce que fait ton établissement, quand tu recrutes…'**
  String get c1DescriptionHint;

  /// A wilaya with its number, e.g. « 05 · Batna ».
  ///
  /// In fr, this message translates to:
  /// **'{code} · {name}'**
  String geoWilayaCode(String code, String name);

  /// Employer bottom nav: my posts (C4).
  ///
  /// In fr, this message translates to:
  /// **'Annonces'**
  String get navPosts;

  /// Employer bottom nav: applicants (C6).
  ///
  /// In fr, this message translates to:
  /// **'Candidats'**
  String get navCandidates;

  /// Employer bottom nav: alerts (coming soon).
  ///
  /// In fr, this message translates to:
  /// **'Alertes'**
  String get navAlerts;

  /// Employer bottom nav: business & settings.
  ///
  /// In fr, this message translates to:
  /// **'Entreprise'**
  String get navCompany;

  /// Student bottom nav: feed (B4).
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// Student bottom nav: my applications (B10).
  ///
  /// In fr, this message translates to:
  /// **'Candidatures'**
  String get navApplications;

  /// Student bottom nav: CV (coming soon).
  ///
  /// In fr, this message translates to:
  /// **'Mon CV'**
  String get navCv;

  /// Student bottom nav: profile & settings.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// Title of a tab that is not built yet.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt disponible'**
  String get soonTitle;

  /// Employer Alertes tab placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Les alertes arrivent bientôt. En attendant, les nouvelles candidatures s’affichent dans « Mes annonces ».'**
  String get soonAlerts;

  /// Student Mon CV tab placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Ton CV automatique arrive bientôt. Ton profil est déjà joint à chaque candidature.'**
  String get soonCv;

  /// Cancel button.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get commonCancel;

  /// Kind of post. Glossary: Job → وظيفة, Mission → مهمة, Événement → فعالية.
  ///
  /// In fr, this message translates to:
  /// **'{kind, select, job{Job} mission{Mission} event{Événement} other{Job}}'**
  String postKind(String kind);

  /// Post category, long form (C3).
  ///
  /// In fr, this message translates to:
  /// **'{category, select, service{Service · restauration} events{Événements} tutoring{Tutorat · cours} sales{Vente · commerce} other{Autre}}'**
  String postCategory(String category);

  /// Post category, short form (feed chips).
  ///
  /// In fr, this message translates to:
  /// **'{category, select, service{Service} events{Événements} tutoring{Tutorat} sales{Vente} other{Autre}}'**
  String postCategoryShort(String category);

  /// Post status pill.
  ///
  /// In fr, this message translates to:
  /// **'{status, select, open{Ouverte} filled{Pourvue} closed{Fermée} other{Ouverte}}'**
  String postStatus(String status);

  /// Pay unit in the C3 « Par » picker.
  ///
  /// In fr, this message translates to:
  /// **'{unit, select, hour{Heure} day{Jour} service{Service} month{Mois} other{Service}}'**
  String postPayUnit(String unit);

  /// Unpaid (volunteering) post. Glossary: Non rémunéré → غير مدفوع.
  ///
  /// In fr, this message translates to:
  /// **'Non rémunéré'**
  String get postUnpaid;

  /// Tag on unpaid event cards. Glossary: Bénévolat → تطوع.
  ///
  /// In fr, this message translates to:
  /// **'Non rémunéré · Bénévolat'**
  String get postUnpaidTag;

  /// Button on a feed card that opens the post.
  ///
  /// In fr, this message translates to:
  /// **'Voir'**
  String get postSee;

  /// Accessibility label of the verified badge next to an employer name.
  ///
  /// In fr, this message translates to:
  /// **'Vérifié'**
  String get postVerified;

  /// Match pill (« 87% »).
  ///
  /// In fr, this message translates to:
  /// **'{match}%'**
  String postMatch(int match);

  /// Accessibility label of the match pill.
  ///
  /// In fr, this message translates to:
  /// **'Correspondance {value} %'**
  String postMatchLabel(String value);

  /// C4 title.
  ///
  /// In fr, this message translates to:
  /// **'Mes annonces'**
  String get c4Title;

  /// C4 filter chip: all posts, with their number.
  ///
  /// In fr, this message translates to:
  /// **'Toutes ({count})'**
  String c4FilterAll(int count);

  /// C4 filter chip: open posts.
  ///
  /// In fr, this message translates to:
  /// **'Ouvertes'**
  String get c4FilterOpen;

  /// C4 filter chip: filled posts.
  ///
  /// In fr, this message translates to:
  /// **'Pourvues'**
  String get c4FilterFilled;

  /// C4 filter chip: closed posts.
  ///
  /// In fr, this message translates to:
  /// **'Fermées'**
  String get c4FilterClosed;

  /// C4 card: number of applicants.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun candidat} =1{1 candidat} other{{count} candidats}}'**
  String c4Candidates(int count);

  /// C4 card: applications not seen yet.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 nouvelle} other{{count} nouvelles}}'**
  String c4New(int count);

  /// C4 card: accepted students out of places.
  ///
  /// In fr, this message translates to:
  /// **'{accepted}/{places} pourvues'**
  String c4Filled(int accepted, int places);

  /// Button that starts a new post (C4) or publishes it (Aperçu).
  ///
  /// In fr, this message translates to:
  /// **'Publier'**
  String get c4Publish;

  /// C4 empty state title.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore d’annonce'**
  String get c4EmptyTitle;

  /// C4 empty state text.
  ///
  /// In fr, this message translates to:
  /// **'Publie ta première annonce : les étudiants disponibles autour de toi la verront tout de suite.'**
  String get c4EmptyText;

  /// C4 empty state button.
  ///
  /// In fr, this message translates to:
  /// **'Publier une annonce'**
  String get c4EmptyAction;

  /// C4 when the chosen filter has no post.
  ///
  /// In fr, this message translates to:
  /// **'Aucune annonce ici pour l’instant.'**
  String get c4NoneInFilter;

  /// Free employer limit reached (3 open posts).
  ///
  /// In fr, this message translates to:
  /// **'Tu as déjà 3 annonces ouvertes. Clôtures-en une pour en publier une autre.'**
  String get c4Limit;

  /// C3 title.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle annonce'**
  String get c3Title;

  /// C3 label: Job / Mission / Événement.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get c3Type;

  /// C3 label: post title (Arabic avoids « العنوان », used for addresses).
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get c3TitleLabel;

  /// C3 title placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Serveur·se en café'**
  String get c3TitleHint;

  /// C3 error: title missing or too short.
  ///
  /// In fr, this message translates to:
  /// **'Écris un titre (3 caractères au moins).'**
  String get c3TitleError;

  /// C3 label: category.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get c3Category;

  /// C3 category picker title.
  ///
  /// In fr, this message translates to:
  /// **'Choisis une catégorie'**
  String get c3CategoryPick;

  /// C3 label: paid or unpaid.
  ///
  /// In fr, this message translates to:
  /// **'Rémunération'**
  String get c3Pay;

  /// C3 segment: paid post.
  ///
  /// In fr, this message translates to:
  /// **'Payé'**
  String get c3Paid;

  /// C3 note: unpaid only for events.
  ///
  /// In fr, this message translates to:
  /// **'« Non rémunéré » est réservé aux événements (bénévolat).'**
  String get c3UnpaidEventsOnly;

  /// C3 note: unpaid events need a verified employer.
  ///
  /// In fr, this message translates to:
  /// **'Le bénévolat est réservé aux organisateurs vérifiés. La vérification arrive bientôt dans l’app.'**
  String get c3UnpaidNeedsVerified;

  /// C3 label: pay amount.
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get c3Amount;

  /// C3 error: pay amount missing.
  ///
  /// In fr, this message translates to:
  /// **'Indique le montant.'**
  String get c3AmountError;

  /// C3 label: pay unit.
  ///
  /// In fr, this message translates to:
  /// **'Par'**
  String get c3Per;

  /// C3 pay unit picker title.
  ///
  /// In fr, this message translates to:
  /// **'Payé par…'**
  String get c3PerPick;

  /// C3 label: date(s) and hours.
  ///
  /// In fr, this message translates to:
  /// **'Quand ?'**
  String get c3When;

  /// C3 segment: one date (or a short range).
  ///
  /// In fr, this message translates to:
  /// **'Date unique'**
  String get c3Once;

  /// C3 segment: every week on chosen days.
  ///
  /// In fr, this message translates to:
  /// **'Récurrent'**
  String get c3Recurring;

  /// C3 error: recurring with no day.
  ///
  /// In fr, this message translates to:
  /// **'Choisis au moins un jour.'**
  String get c3DaysError;

  /// C3 label: date of a one-time post.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get c3Date;

  /// C3 label: optional last day.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’au (facultatif)'**
  String get c3DateUntil;

  /// C3 error: date missing or past.
  ///
  /// In fr, this message translates to:
  /// **'Choisis une date à venir.'**
  String get c3DateError;

  /// C3 error: end date before start or too far.
  ///
  /// In fr, this message translates to:
  /// **'Choisis une fin après le début, 60 jours au plus.'**
  String get c3DateUntilError;

  /// C3 label: start time.
  ///
  /// In fr, this message translates to:
  /// **'Début'**
  String get c3Start;

  /// C3 label: end time.
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get c3End;

  /// C3 error: start and end times equal.
  ///
  /// In fr, this message translates to:
  /// **'La fin doit être différente du début.'**
  String get c3TimesError;

  /// C3 label: where the work happens.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get c3Address;

  /// C3 helper under the prefilled address.
  ///
  /// In fr, this message translates to:
  /// **'Pré-remplie depuis ton profil.'**
  String get c3AddressHelper;

  /// C3 commune picker hint before typing.
  ///
  /// In fr, this message translates to:
  /// **'Tape le nom de la commune.'**
  String get c3CommuneEmpty;

  /// C3 label: how many students are needed.
  ///
  /// In fr, this message translates to:
  /// **'Nombre de personnes'**
  String get c3Places;

  /// C3 line under the places label.
  ///
  /// In fr, this message translates to:
  /// **'Places à pourvoir'**
  String get c3PlacesHint;

  /// Accessibility label of the − button.
  ///
  /// In fr, this message translates to:
  /// **'Moins'**
  String get c3Less;

  /// Accessibility label of the + button.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get c3More;

  /// C3 label: required skills.
  ///
  /// In fr, this message translates to:
  /// **'Compétences demandées'**
  String get c3Skills;

  /// C3 chip that opens the skills list.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get c3AddSkill;

  /// C3 skills picker title.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une compétence'**
  String get c3SkillsPick;

  /// C3 label: languages needed.
  ///
  /// In fr, this message translates to:
  /// **'Langues'**
  String get c3Languages;

  /// C3 label: description.
  ///
  /// In fr, this message translates to:
  /// **'Description (optionnelle)'**
  String get c3Description;

  /// C3 description placeholder.
  ///
  /// In fr, this message translates to:
  /// **'Les tâches, l’ambiance, ce qui est offert (repas, transport…)'**
  String get c3DescriptionHint;

  /// C3 button and preview screen title.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu'**
  String get c3Preview;

  /// Aperçu info box.
  ///
  /// In fr, this message translates to:
  /// **'Voici comment les étudiants verront ton annonce.'**
  String get previewInfo;

  /// Aperçu section: the feed card.
  ///
  /// In fr, this message translates to:
  /// **'Dans le fil'**
  String get previewInFeed;

  /// Aperçu section: summary rows.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif'**
  String get previewSummary;

  /// Aperçu row label: when.
  ///
  /// In fr, this message translates to:
  /// **'Quand'**
  String get previewWhen;

  /// Aperçu row label: place.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get previewWhere;

  /// Aperçu row label: places.
  ///
  /// In fr, this message translates to:
  /// **'Places'**
  String get previewPlaces;

  /// Aperçu row label: skills.
  ///
  /// In fr, this message translates to:
  /// **'Compétences'**
  String get previewSkills;

  /// Aperçu: back to the form.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get previewEdit;

  /// Aperçu: number of available students (bold part).
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 étudiant} other{{count} étudiants}}'**
  String previewAvailableCount(int count);

  /// Aperçu: rest of the sentence after the count.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{à moins de 10 km est disponible sur ces créneaux.} other{à moins de 10 km sont disponibles sur ces créneaux.}}'**
  String previewAvailableRest(int count);

  /// Aperçu: no available student nearby.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore d’étudiant disponible à moins de 10 km sur ces créneaux. Ton annonce reste visible dans le fil.'**
  String get previewAvailableNone;

  /// Publishing without a business profile.
  ///
  /// In fr, this message translates to:
  /// **'Complète d’abord le profil de ton entreprise.'**
  String get previewNeedsCompany;

  /// Success screen title after publishing.
  ///
  /// In fr, this message translates to:
  /// **'C’est fait !'**
  String get publishedTitle;

  /// Success screen text.
  ///
  /// In fr, this message translates to:
  /// **'Ton annonce est en ligne. Les candidatures arrivent dans tes annonces.'**
  String get publishedText;

  /// Success screen: open the post (C5).
  ///
  /// In fr, this message translates to:
  /// **'Voir mon annonce'**
  String get publishedView;

  /// Success screen: back to C4.
  ///
  /// In fr, this message translates to:
  /// **'Retour à l’accueil'**
  String get publishedHome;

  /// C5 title.
  ///
  /// In fr, this message translates to:
  /// **'Annonce'**
  String get c5Title;

  /// C5 stat label under the number of applications.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{candidature} other{candidatures}}'**
  String c5StatApplications(int count);

  /// C5 stat label under the number of new applications.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{nouvelle} other{nouvelles}}'**
  String c5StatNew(int count);

  /// C5 stat label under « accepted/places ».
  ///
  /// In fr, this message translates to:
  /// **'pourvues'**
  String get c5StatFilled;

  /// C5 row: open the applicants of this post.
  ///
  /// In fr, this message translates to:
  /// **'Voir les candidats'**
  String get c5SeeCandidates;

  /// C5 row subtitle: number of applications.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune candidature pour l’instant} =1{1 candidature} other{{count} candidatures}}'**
  String c5CandidatesCount(int count);

  /// C5 row subtitle, appended when some are new.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{, dont 1 nouvelle} other{, dont {count} nouvelles}}'**
  String c5CandidatesNew(int count);

  /// C5 section: description and tags.
  ///
  /// In fr, this message translates to:
  /// **'Résumé'**
  String get c5Summary;

  /// C5 button: close the post.
  ///
  /// In fr, this message translates to:
  /// **'Clôturer'**
  String get c5Close;

  /// C5 confirm sheet title.
  ///
  /// In fr, this message translates to:
  /// **'Clôturer cette annonce ?'**
  String get c5CloseTitle;

  /// C5 confirm sheet text.
  ///
  /// In fr, this message translates to:
  /// **'Elle disparaît du fil et plus personne ne peut postuler. Les candidats déjà acceptés gardent ton contact.'**
  String get c5CloseText;

  /// C5 confirm sheet button.
  ///
  /// In fr, this message translates to:
  /// **'Clôturer l’annonce'**
  String get c5CloseConfirm;

  /// C5 notice after closing.
  ///
  /// In fr, this message translates to:
  /// **'Annonce clôturée.'**
  String get c5Closed;

  /// C5 when the post can't be found.
  ///
  /// In fr, this message translates to:
  /// **'Cette annonce n’existe plus.'**
  String get c5NotFound;

  /// Load error state title (F · Erreur avec réessai).
  ///
  /// In fr, this message translates to:
  /// **'Oups, ça n’a pas marché'**
  String get errorTitle;

  /// Load error state text.
  ///
  /// In fr, this message translates to:
  /// **'On n’a pas pu charger cette page. Ce n’est pas de ta faute, réessaie dans un instant.'**
  String get errorText;

  /// Offline state title (F · Pas de connexion).
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion'**
  String get offlineTitle;

  /// Offline state text.
  ///
  /// In fr, this message translates to:
  /// **'Vérifie ton Wi-Fi ou tes données mobiles, puis réessaie.'**
  String get offlineText;

  /// Currency after an amount box (Algerian dinar).
  ///
  /// In fr, this message translates to:
  /// **'DA'**
  String get commonCurrency;

  /// C3 label: commune of the workplace (prefilled from the business profile).
  ///
  /// In fr, this message translates to:
  /// **'Commune'**
  String get c3Commune;

  /// C3 commune picker title.
  ///
  /// In fr, this message translates to:
  /// **'Commune du lieu de travail'**
  String get c3CommunePick;

  /// C3 time picker hint when empty.
  ///
  /// In fr, this message translates to:
  /// **'Choisir l’heure'**
  String get c3TimePick;

  /// Weekday name inside a sentence (lower case in French).
  ///
  /// In fr, this message translates to:
  /// **'{day, select, mon{lundi} tue{mardi} wed{mercredi} thu{jeudi} fri{vendredi} sat{samedi} other{dimanche}}'**
  String fmtDayLong(String day);

  /// Moment of the day after a weekday (« samedi matin »).
  ///
  /// In fr, this message translates to:
  /// **'{slot, select, morning{matin} afternoon{après-midi} evening{soir} other{nuit}}'**
  String fmtSlotInline(String slot);

  /// A weekday (or days) and a moment: « samedi matin ».
  ///
  /// In fr, this message translates to:
  /// **'{day} {slot}'**
  String fmtDaySlot(String day, String slot);

  /// Joins the last item of a list.
  ///
  /// In fr, this message translates to:
  /// **'{first} et {last}'**
  String fmtListAnd(String first, String last);

  /// B7: which of the student's free moments the post uses.
  ///
  /// In fr, this message translates to:
  /// **'{slots} {count, plural, =1{est libre} other{sont libres}} dans ton calendrier.'**
  String fmtFreeSlots(String slots, int count);

  /// B4 greeting above the first name.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour,'**
  String get b4Hello;

  /// B4 search box hint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un job, une ville…'**
  String get b4SearchHint;

  /// B4: tooltip of the button that empties the search box.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la recherche'**
  String get b4SearchClear;

  /// B4 segmented control: kind of posts (plural).
  ///
  /// In fr, this message translates to:
  /// **'{kind, select, job{Jobs} mission{Missions} other{Événements}}'**
  String b4Kind(String kind);

  /// B4 tab: posts that fit the student's free time, best match first.
  ///
  /// In fr, this message translates to:
  /// **'Pour toi'**
  String get b4ForYou;

  /// B4 tab: every open post, newest first.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get b4All;

  /// B4 category tiles (short).
  ///
  /// In fr, this message translates to:
  /// **'{category, select, all{Tout} service{Service} events{Événements} tutoring{Tutorat} sales{Vente} other{Autre}}'**
  String b4Category(String category);

  /// B4 line under the categories on « Pour toi ».
  ///
  /// In fr, this message translates to:
  /// **'Près de chez toi, selon tes dispos et tes compétences'**
  String get b4HintForYou;

  /// B4 line under the categories on « Tout ».
  ///
  /// In fr, this message translates to:
  /// **'Toutes les offres, partout, les plus récentes d’abord'**
  String get b4HintAll;

  /// B4 card button that opens the post.
  ///
  /// In fr, this message translates to:
  /// **'Voir'**
  String get b4See;

  /// B4 banner when the feed comes from the cache.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : voici les dernières offres chargées.'**
  String get b4Offline;

  /// F « Fil vide » title.
  ///
  /// In fr, this message translates to:
  /// **'Rien pour l’instant'**
  String get b4EmptyTitle;

  /// F « Fil vide » on « Pour toi ».
  ///
  /// In fr, this message translates to:
  /// **'Aucune offre près de chez toi ne tombe dans tes créneaux. Élargis tes disponibilités ou regarde toutes les offres.'**
  String get b4EmptyText;

  /// F « Fil vide » main button (opens the weekly grid).
  ///
  /// In fr, this message translates to:
  /// **'Modifier mes disponibilités'**
  String get b4EmptyEdit;

  /// F « Fil vide » link to the « Tout » tab.
  ///
  /// In fr, this message translates to:
  /// **'Voir toutes les offres'**
  String get b4EmptySeeAll;

  /// F « Fil vide » on « Tout ».
  ///
  /// In fr, this message translates to:
  /// **'Aucune offre ouverte pour le moment. Reviens un peu plus tard.'**
  String get b4EmptyAllText;

  /// F « Aucun résultat » title.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get b4NoResultTitle;

  /// F « Aucun résultat » after a search.
  ///
  /// In fr, this message translates to:
  /// **'Pas d’offre pour « {query} ». Essaie un autre mot ou retire un filtre.'**
  String b4NoResultSearch(String query);

  /// F « Aucun résultat » for a category without posts.
  ///
  /// In fr, this message translates to:
  /// **'Pas d’offre dans cette catégorie pour l’instant.'**
  String get b4NoResultCategory;

  /// F « Aucun résultat » button: clears search and category.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser les filtres'**
  String get b4Reset;

  /// Place of a post and its distance.
  ///
  /// In fr, this message translates to:
  /// **'{place} · {distance}'**
  String postPlaceKm(String place, String distance);

  /// Tag and disabled button once the student has applied.
  ///
  /// In fr, this message translates to:
  /// **'Candidature envoyée'**
  String get postApplied;

  /// B7 tile label: when the post happens.
  ///
  /// In fr, this message translates to:
  /// **'{recurring, select, true{Dates} other{Date}}'**
  String b7Dates(String recurring);

  /// B7 tile label.
  ///
  /// In fr, this message translates to:
  /// **'Horaires'**
  String get b7Hours;

  /// B7 tile label.
  ///
  /// In fr, this message translates to:
  /// **'Places restantes'**
  String get b7Places;

  /// B7: places left out of the total.
  ///
  /// In fr, this message translates to:
  /// **'{left} sur {total}'**
  String b7PlacesValue(int left, int total);

  /// B7 tile label.
  ///
  /// In fr, this message translates to:
  /// **'Distance'**
  String get b7Distance;

  /// B8 tile label: where the event happens.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get b8Place;

  /// B7 green box title.
  ///
  /// In fr, this message translates to:
  /// **'Ça colle à tes dispos'**
  String get b7FitTitle;

  /// B7 box when the hours are outside the student's free time.
  ///
  /// In fr, this message translates to:
  /// **'En dehors de tes dispos'**
  String get b7NoFitTitle;

  /// B7 box text when nothing overlaps.
  ///
  /// In fr, this message translates to:
  /// **'Ces horaires ne tombent pas dans tes créneaux libres. Tu peux quand même postuler.'**
  String get b7NoFitText;

  /// B7 section label.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get b7Address;

  /// B7 section label.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get b7Description;

  /// B7 section label: skills and languages asked.
  ///
  /// In fr, this message translates to:
  /// **'Prérequis'**
  String get b7Requirements;

  /// B7: screen-reader label of a required skill the student has.
  ///
  /// In fr, this message translates to:
  /// **'{skill} (tu l’as)'**
  String b7OwnedSkill(String skill);

  /// B7 main button.
  ///
  /// In fr, this message translates to:
  /// **'Postuler'**
  String get b7Apply;

  /// B8 main button (unpaid event).
  ///
  /// In fr, this message translates to:
  /// **'Participer'**
  String get b8Join;

  /// B7 disabled button: the post no longer takes applications.
  ///
  /// In fr, this message translates to:
  /// **'Annonce fermée'**
  String get b7Closed;

  /// B7 disabled button: every place is taken.
  ///
  /// In fr, this message translates to:
  /// **'Complet'**
  String get b7Full;

  /// B7 when the post was removed or closed.
  ///
  /// In fr, this message translates to:
  /// **'Cette offre n’est plus disponible.'**
  String get b7NotFound;

  /// B7 employer card when the business is not verified.
  ///
  /// In fr, this message translates to:
  /// **'Non vérifié'**
  String get b7Unverified;

  /// B8 card title (unpaid volunteering).
  ///
  /// In fr, this message translates to:
  /// **'Ce que tu y gagnes'**
  String get b8GainsTitle;

  /// B8 gain 1 title.
  ///
  /// In fr, this message translates to:
  /// **'Attestation de participation'**
  String get b8Gain1Title;

  /// B8 gain 1 text.
  ///
  /// In fr, this message translates to:
  /// **'Demande-la à l’organisateur à la fin de l’événement.'**
  String get b8Gain1Text;

  /// B8 gain 2 title.
  ///
  /// In fr, this message translates to:
  /// **'Expérience terrain'**
  String get b8Gain2Title;

  /// B8 gain 2 text.
  ///
  /// In fr, this message translates to:
  /// **'Une vraie expérience à mettre en avant sur ton CV.'**
  String get b8Gain2Text;

  /// B8 gain 3 title.
  ///
  /// In fr, this message translates to:
  /// **'Réseau'**
  String get b8Gain3Title;

  /// B8 gain 3 text.
  ///
  /// In fr, this message translates to:
  /// **'Rencontre d’autres bénévoles et des partenaires locaux.'**
  String get b8Gain3Text;

  /// Screen-reader text while a list loads.
  ///
  /// In fr, this message translates to:
  /// **'Chargement…'**
  String get commonLoading;

  /// Status pill of an application (B10, C6, C7). Glossary: Candidature → طلب.
  ///
  /// In fr, this message translates to:
  /// **'{status, select, sent{Envoyée} viewed{Vue} accepted{Acceptée} declined{Refusée} other{Envoyée}}'**
  String appStatus(String status);

  /// Button on an accepted application (B10, C7) that opens D3.
  ///
  /// In fr, this message translates to:
  /// **'Voir le contact'**
  String get appSeeContact;

  /// How many skills a profile lists (B9 « Ton profil »).
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune compétence} =1{1 compétence} other{{count} compétences}}'**
  String appSkillsCount(int count);

  /// B9 top bar title.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer ta candidature'**
  String get b9Title;

  /// B9 section label above the profile card.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui sera envoyé'**
  String get b9WhatIsSent;

  /// B9: the profile row of « Ce qui sera envoyé ».
  ///
  /// In fr, this message translates to:
  /// **'Ton profil'**
  String get b9Profile;

  /// B9: the student's free slots that the post uses.
  ///
  /// In fr, this message translates to:
  /// **'Dispos correspondantes'**
  String get b9Slots;

  /// B9 when the post is outside the student's free slots.
  ///
  /// In fr, this message translates to:
  /// **'Aucune de tes dispos ne correspond à ces horaires.'**
  String get b9NoSlots;

  /// B9 label of the message box.
  ///
  /// In fr, this message translates to:
  /// **'Petit mot (optionnel)'**
  String get b9Message;

  /// B9 hint inside the message box.
  ///
  /// In fr, this message translates to:
  /// **'Ex. J’ai déjà travaillé en salle l’été dernier.'**
  String get b9MessageHint;

  /// B9 error: the message holds a phone number or a link.
  ///
  /// In fr, this message translates to:
  /// **'Retire le numéro ou le lien : les contacts sont partagés après acceptation.'**
  String get b9MessageContact;

  /// B9 bottom button.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer et envoyer'**
  String get b9Send;

  /// B9 error: the post was closed meanwhile.
  ///
  /// In fr, this message translates to:
  /// **'Cette offre n’accepte plus de candidatures.'**
  String get b9NotOpen;

  /// B9 error: no place left.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les places sont déjà prises.'**
  String get b9Full;

  /// B9 error: applied twice.
  ///
  /// In fr, this message translates to:
  /// **'Tu as déjà postulé à cette offre.'**
  String get b9Already;

  /// B9 error: the profile is not finished.
  ///
  /// In fr, this message translates to:
  /// **'Termine ton profil (avec ton numéro) avant de postuler.'**
  String get b9Incomplete;

  /// B9 « Candidature envoyée » title.
  ///
  /// In fr, this message translates to:
  /// **'Candidature envoyée !'**
  String get b9DoneTitle;

  /// B9 « Candidature envoyée » text; {employer} is the business name.
  ///
  /// In fr, this message translates to:
  /// **'{employer} a reçu ton profil. Suis sa réponse dans « Mes candidatures ».'**
  String b9DoneText(String employer);

  /// B9 « Candidature envoyée » main button → B10.
  ///
  /// In fr, this message translates to:
  /// **'Voir mes candidatures'**
  String get b9DoneSeeAll;

  /// B9 « Candidature envoyée » link → B4.
  ///
  /// In fr, this message translates to:
  /// **'Continuer à chercher'**
  String get b9DoneKeepLooking;

  /// B10 title.
  ///
  /// In fr, this message translates to:
  /// **'Mes candidatures'**
  String get b10Title;

  /// B10 tab: applications still in play.
  ///
  /// In fr, this message translates to:
  /// **'Actives ({count})'**
  String b10Active(int count);

  /// B10 tab: finished applications.
  ///
  /// In fr, this message translates to:
  /// **'Passées ({count})'**
  String b10Past(int count);

  /// B10 empty « Actives » title.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de candidature'**
  String get b10EmptyTitle;

  /// B10 empty « Actives » text.
  ///
  /// In fr, this message translates to:
  /// **'Postule à une offre : elle apparaîtra ici avec la réponse de l’employeur.'**
  String get b10EmptyText;

  /// B10 empty « Actives » button → B4.
  ///
  /// In fr, this message translates to:
  /// **'Voir les offres'**
  String get b10EmptyAction;

  /// B10 empty « Passées » text.
  ///
  /// In fr, this message translates to:
  /// **'Tes candidatures terminées apparaîtront ici.'**
  String get b10EmptyPast;

  /// B10 banner when showing the saved list offline.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : voici tes candidatures déjà chargées.'**
  String get b10Offline;

  /// C6 title.
  ///
  /// In fr, this message translates to:
  /// **'Candidats'**
  String get c6Title;

  /// C6 subtitle: number of applications.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune candidature} =1{1 candidature} other{{count} candidatures}}'**
  String c6Count(int count);

  /// C6 sort: best match first.
  ///
  /// In fr, this message translates to:
  /// **'Meilleure correspondance'**
  String get c6SortMatch;

  /// C6 sort: newest first.
  ///
  /// In fr, this message translates to:
  /// **'Plus récents'**
  String get c6SortRecent;

  /// C6 pill on an application the employer hasn't opened.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get c6New;

  /// C6 card button → C7.
  ///
  /// In fr, this message translates to:
  /// **'Voir le profil complet'**
  String get c6SeeProfile;

  /// C6 empty title.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de candidat'**
  String get c6EmptyTitle;

  /// C6 empty text.
  ///
  /// In fr, this message translates to:
  /// **'Les étudiants qui postulent à tes annonces apparaîtront ici.'**
  String get c6EmptyText;

  /// C7 top bar title.
  ///
  /// In fr, this message translates to:
  /// **'Candidat'**
  String get c7Title;

  /// C7: which post the application is for.
  ///
  /// In fr, this message translates to:
  /// **'Pour « {post} »'**
  String c7For(String post);

  /// C7 section label.
  ///
  /// In fr, this message translates to:
  /// **'Compétences'**
  String get c7Skills;

  /// C7 section label above the student's bio.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get c7About;

  /// C7 button.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get c7Accept;

  /// C7 button.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get c7Decline;

  /// C7 confirmation sheet title.
  ///
  /// In fr, this message translates to:
  /// **'Accepter {name} ?'**
  String c7AcceptTitle(String name);

  /// C7 confirmation sheet text (acceptance reveals both phones).
  ///
  /// In fr, this message translates to:
  /// **'Vos numéros seront partagés pour vous mettre d’accord sur les détails.'**
  String get c7AcceptText;

  /// C7 confirmation sheet title.
  ///
  /// In fr, this message translates to:
  /// **'Refuser cette candidature ?'**
  String get c7DeclineTitle;

  /// C7 confirmation sheet text.
  ///
  /// In fr, this message translates to:
  /// **'Elle passera en « Refusée ». Ce choix est définitif.'**
  String get c7DeclineText;

  /// C7 error: accepting when the post is full.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les places de cette annonce sont prises.'**
  String get c7Full;

  /// C7 error: accepting on a filled or closed post.
  ///
  /// In fr, this message translates to:
  /// **'Cette annonce est pourvue ou fermée : tu ne peux plus accepter.'**
  String get c7NotOpen;

  /// C7 when the application can't be found.
  ///
  /// In fr, this message translates to:
  /// **'Cette candidature n’existe plus.'**
  String get c7NotFound;

  /// C7 notice after refusing.
  ///
  /// In fr, this message translates to:
  /// **'Candidature refusée.'**
  String get c7Declined;

  /// D3 title (both sides).
  ///
  /// In fr, this message translates to:
  /// **'Candidature acceptée !'**
  String get d3Title;

  /// D3 text for the student.
  ///
  /// In fr, this message translates to:
  /// **'Contacte l’employeur pour confirmer les détails.'**
  String get d3TextStudent;

  /// D3 text for the employer; {name} is the student.
  ///
  /// In fr, this message translates to:
  /// **'Contacte {name} pour convenir des détails.'**
  String d3TextEmployer(String name);

  /// D3 label above the phone number.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get d3Phone;

  /// D3 button that opens WhatsApp.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp'**
  String get d3WhatsApp;

  /// D3 button that starts a call.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get d3Call;

  /// D3 safety note for students.
  ///
  /// In fr, this message translates to:
  /// **'Ne paie jamais pour obtenir un job.'**
  String get d3Safety;

  /// D3 when the application isn't accepted (no contact).
  ///
  /// In fr, this message translates to:
  /// **'Le numéro n’est visible qu’après acceptation.'**
  String get d3Hidden;

  /// D3 notice when WhatsApp or the dialer can't be opened.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’ouvrir l’application.'**
  String get d3OpenFailed;

  /// Studies in one line: « M1 Informatique » (B9, C6, C7). {year} is short (L3, M1).
  ///
  /// In fr, this message translates to:
  /// **'{year} {field}'**
  String appStudies(String year, String field);

  /// Short study year before the field (« M1 Informatique »). Arabic keeps the full words.
  ///
  /// In fr, this message translates to:
  /// **'{year, select, l1{L1} l2{L2} l3{L3} m1{M1} m2{M2} phd{Doctorat} other{}}'**
  String appYearShort(String year);

  /// C7: the student's message in quotes (no-break spaces in French).
  ///
  /// In fr, this message translates to:
  /// **'« {message} »'**
  String c7Quote(String message);

  /// C7 confirmation sheet: accept button.
  ///
  /// In fr, this message translates to:
  /// **'Oui, accepter'**
  String get c7AcceptConfirm;

  /// C7 confirmation sheet: decline button.
  ///
  /// In fr, this message translates to:
  /// **'Oui, refuser'**
  String get c7DeclineConfirm;

  /// C6 subtitle for one post: « Serveur·se en café · 12 candidatures ».
  ///
  /// In fr, this message translates to:
  /// **'{post} · {count}'**
  String c6PostCount(String post, String count);

  /// C6 card (all posts): which post, and when.
  ///
  /// In fr, this message translates to:
  /// **'{post} · {ago}'**
  String c6ForPost(String post, String ago);

  /// D2 title (Profil / Entreprise tab).
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get d2Title;

  /// D2 profile card button: edit the profile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get d2Edit;

  /// D2 section label above Langue / Modifier le profil / Mes disponibilités (shown in capitals).
  ///
  /// In fr, this message translates to:
  /// **'Préférences'**
  String get d2Preferences;

  /// D2 row opening the language choice (A3); its value is the current language's name.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get d2Language;

  /// D2 row: edit the profile (student B1–B3, employer C1).
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get d2EditProfile;

  /// D2 danger row: delete the account and all its data (Law 18-07).
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte'**
  String get d2Delete;

  /// D2 delete confirmation sheet title.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ton compte ?'**
  String get d2DeleteTitle;

  /// D2 delete confirmation text, student account.
  ///
  /// In fr, this message translates to:
  /// **'Ton profil et tes candidatures seront effacés définitivement. C’est irréversible.'**
  String get d2DeleteTextStudent;

  /// D2 delete confirmation text, employer account.
  ///
  /// In fr, this message translates to:
  /// **'Ton entreprise, tes annonces et leurs candidatures seront effacées définitivement. C’est irréversible.'**
  String get d2DeleteTextEmployer;

  /// D2 delete confirmation button.
  ///
  /// In fr, this message translates to:
  /// **'Oui, supprimer'**
  String get d2DeleteConfirm;

  /// D2 profile card, second line when the profile isn't set up yet (the e-mail stands in for the name).
  ///
  /// In fr, this message translates to:
  /// **'Profil à compléter'**
  String get d2ProfileIncomplete;

  /// D2 profile card, second line when the profile can't be loaded (offline).
  ///
  /// In fr, this message translates to:
  /// **'Profil indisponible pour le moment'**
  String get d2ProfileUnavailable;

  /// D2 footer with the app version (brand name stays Latin).
  ///
  /// In fr, this message translates to:
  /// **'DebrJournya · version {version}'**
  String d2Version(String version);

  /// Banner: an e-mailed sign-in link that is too old or already used opened the app.
  ///
  /// In fr, this message translates to:
  /// **'Ce lien a expiré ou a déjà servi. Demandes-en un nouveau ou connecte-toi.'**
  String get linkExpired;

  /// Banner: the user refused or left the Google sign-in page.
  ///
  /// In fr, this message translates to:
  /// **'Connexion annulée.'**
  String get linkCancelled;

  /// D2 section label above E-mail / Mot de passe (shown in capitals).
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get d2Account;

  /// D2 row: the account's e-mail address (shown below), opens « Changer d’e-mail ».
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get d2Email;

  /// D2 row: opens « Changer le mot de passe ».
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get d2Password;

  /// D2 e-mail row, trailing value for a Google account (its address can't be changed here).
  ///
  /// In fr, this message translates to:
  /// **'via Google'**
  String get d2SignedInWithGoogle;

  /// D2 banner after the e-mail change.
  ///
  /// In fr, this message translates to:
  /// **'Ton adresse e-mail a été modifiée.'**
  String get d2EmailChanged;

  /// D2 banner after the password change.
  ///
  /// In fr, this message translates to:
  /// **'Ton mot de passe a été modifié.'**
  String get d2PasswordChanged;

  /// Change e-mail screen title (top bar).
  ///
  /// In fr, this message translates to:
  /// **'Changer d’e-mail'**
  String get emailChangeTitle;

  /// Change e-mail screen: the current address; email address.
  ///
  /// In fr, this message translates to:
  /// **'Adresse actuelle : {email}'**
  String emailChangeCurrent(String email);

  /// Change e-mail screen lead.
  ///
  /// In fr, this message translates to:
  /// **'Entre ta nouvelle adresse et ton mot de passe actuel pour confirmer que c’est bien toi.'**
  String get emailChangeLead;

  /// Change e-mail screen: field label.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle adresse e-mail'**
  String get emailChangeNewLabel;

  /// Change e-mail / password screens: field label for the password in use.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe actuel'**
  String get authCurrentPasswordLabel;

  /// Error: the new address is the current one.
  ///
  /// In fr, this message translates to:
  /// **'C’est déjà ton adresse.'**
  String get authSameEmail;

  /// Error: the current password typed is wrong.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe incorrect.'**
  String get authWrongPassword;

  /// Change password screen title (top bar).
  ///
  /// In fr, this message translates to:
  /// **'Changer le mot de passe'**
  String get passwordChangeTitle;

  /// Change password screen lead.
  ///
  /// In fr, this message translates to:
  /// **'Entre ton mot de passe actuel, puis le nouveau.'**
  String get passwordChangeLead;

  /// Change password screen: field label for the new password.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get passwordChangeNewLabel;

  /// D5 tab and title: help.
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get d5Help;

  /// D5 tab and title: privacy policy.
  ///
  /// In fr, this message translates to:
  /// **'Confidentialité'**
  String get d5Privacy;

  /// D5 tab: terms of use (short).
  ///
  /// In fr, this message translates to:
  /// **'CGU'**
  String get d5Terms;

  /// D5 title and D2 row: terms of use.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d’utilisation'**
  String get d5TermsTitle;

  /// D5 Aide: FAQ section label (shown uppercase).
  ///
  /// In fr, this message translates to:
  /// **'Questions fréquentes'**
  String get d5Faq;

  /// D5 FAQ question.
  ///
  /// In fr, this message translates to:
  /// **'Est-ce que l’application est gratuite ?'**
  String get d5FaqFreeQ;

  /// D5 FAQ answer.
  ///
  /// In fr, this message translates to:
  /// **'Oui, chercher et postuler est gratuit pour les étudiants. Les employeurs publient jusqu’à 3 annonces actives gratuitement.'**
  String get d5FaqFreeA;

  /// D5 FAQ question.
  ///
  /// In fr, this message translates to:
  /// **'Comment l’employeur me contacte ?'**
  String get d5FaqContactQ;

  /// D5 FAQ answer.
  ///
  /// In fr, this message translates to:
  /// **'Ton numéro reste caché. Quand un employeur accepte ta candidature, vous voyez chacun le numéro de l’autre et vous continuez par appel ou WhatsApp.'**
  String get d5FaqContactA;

  /// D5 FAQ question.
  ///
  /// In fr, this message translates to:
  /// **'Mon CV est-il envoyé à un serveur ?'**
  String get d5FaqCvQ;

  /// D5 FAQ answer.
  ///
  /// In fr, this message translates to:
  /// **'Non. Ton CV est fabriqué sur ton téléphone à partir de ton profil. Quand tu postules, l’employeur voit les mêmes informations, sans ton numéro tant qu’il ne t’a pas accepté.'**
  String get d5FaqCvA;

  /// D5 FAQ question.
  ///
  /// In fr, this message translates to:
  /// **'Comment supprimer mon compte ?'**
  String get d5FaqDeleteQ;

  /// D5 FAQ answer; « Supprimer mon compte » is the D2 row.
  ///
  /// In fr, this message translates to:
  /// **'Dans Réglages, touche « Supprimer mon compte ». Ton profil, tes candidatures et tes annonces sont effacés.'**
  String get d5FaqDeleteA;

  /// D5 FAQ question; « Pour toi » is the B4 tab.
  ///
  /// In fr, this message translates to:
  /// **'Pourquoi certaines annonces ne sont pas dans « Pour toi » ?'**
  String get d5FaqMatchQ;

  /// D5 FAQ answer.
  ///
  /// In fr, this message translates to:
  /// **'« Pour toi » montre seulement les annonces qui tombent dans tes disponibilités. Mets à jour « Mes disponibilités » ou regarde « Tout ».'**
  String get d5FaqMatchA;

  /// D5 FAQ question (employers).
  ///
  /// In fr, this message translates to:
  /// **'Combien d’annonces puis-je publier ?'**
  String get d5FaqPostsQ;

  /// D5 FAQ answer.
  ///
  /// In fr, this message translates to:
  /// **'Trois annonces actives à la fois. Une annonce pourvue ou fermée libère une place.'**
  String get d5FaqPostsA;

  /// D5 Aide: contact form section label (shown uppercase).
  ///
  /// In fr, this message translates to:
  /// **'Nous écrire'**
  String get d5Write;

  /// D5 contact form: subject field label.
  ///
  /// In fr, this message translates to:
  /// **'Sujet'**
  String get d5Subject;

  /// D5 subject option.
  ///
  /// In fr, this message translates to:
  /// **'Problème avec une candidature'**
  String get d5SubjectApplication;

  /// D5 subject option.
  ///
  /// In fr, this message translates to:
  /// **'Problème avec une annonce'**
  String get d5SubjectPost;

  /// D5 subject option.
  ///
  /// In fr, this message translates to:
  /// **'Mon compte'**
  String get d5SubjectAccount;

  /// D5 subject option: a bug.
  ///
  /// In fr, this message translates to:
  /// **'L’application ne marche pas'**
  String get d5SubjectBug;

  /// D5 subject option.
  ///
  /// In fr, this message translates to:
  /// **'Autre chose'**
  String get d5SubjectOther;

  /// D5 contact form: message label.
  ///
  /// In fr, this message translates to:
  /// **'Message'**
  String get d5Message;

  /// D5 contact form: message hint.
  ///
  /// In fr, this message translates to:
  /// **'Décris ton problème…'**
  String get d5MessageHint;

  /// D5 contact form: message too short.
  ///
  /// In fr, this message translates to:
  /// **'Écris au moins 10 caractères.'**
  String get d5MessageTooShort;

  /// D5 contact form button.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get d5Send;

  /// D5: notice once the message is sent.
  ///
  /// In fr, this message translates to:
  /// **'Message envoyé. On te répond par e-mail.'**
  String get d5Sent;

  /// D5: more than 5 messages in a day.
  ///
  /// In fr, this message translates to:
  /// **'Tu as envoyé beaucoup de messages aujourd’hui. Réessaie demain.'**
  String get d5TooMany;

  /// D5 Aide opened before sign-in: replaces the form.
  ///
  /// In fr, this message translates to:
  /// **'Connecte-toi pour nous écrire.'**
  String get d5SignInToWrite;

  /// D5 Confidentialité / CGU: date line at the top.
  ///
  /// In fr, this message translates to:
  /// **'Dernière mise à jour : 10 décembre 2026'**
  String get d5Updated;

  /// D5 privacy: section title.
  ///
  /// In fr, this message translates to:
  /// **'Ce que nous gardons'**
  String get d5PrivacyCollectT;

  /// D5 privacy: section text.
  ///
  /// In fr, this message translates to:
  /// **'Ton e-mail, ton profil (nom, université, filière, compétences, disponibilités, langues), ta commune, ton numéro de téléphone, tes candidatures et, pour les employeurs, l’entreprise et ses annonces. Jamais ta position exacte.'**
  String get d5PrivacyCollectB;

  /// D5 privacy: section title.
  ///
  /// In fr, this message translates to:
  /// **'Qui voit quoi'**
  String get d5PrivacySeeT;

  /// D5 privacy: section text.
  ///
  /// In fr, this message translates to:
  /// **'Un employeur voit ton profil seulement si tu postules à son annonce. Ton numéro n’est montré qu’après l’acceptation, et ta commune jamais plus précisément. Les adresses des employeurs sont publiques.'**
  String get d5PrivacySeeB;

  /// D5 privacy: section title.
  ///
  /// In fr, this message translates to:
  /// **'Ton CV'**
  String get d5PrivacyCvT;

  /// D5 privacy: section text.
  ///
  /// In fr, this message translates to:
  /// **'Le PDF est fabriqué sur ton téléphone. Il ne part que si tu choisis de le partager.'**
  String get d5PrivacyCvB;

  /// D5 privacy: section title.
  ///
  /// In fr, this message translates to:
  /// **'Où et combien de temps'**
  String get d5PrivacyWhereT;

  /// D5 privacy: section text.
  ///
  /// In fr, this message translates to:
  /// **'Les données sont hébergées par Firebase (Google, Union européenne) et gardées tant que ton compte existe. Les notifications ne contiennent que le type de notification et le titre de l’annonce.'**
  String get d5PrivacyWhereB;

  /// D5 privacy: section title.
  ///
  /// In fr, this message translates to:
  /// **'Pas de publicité ciblée'**
  String get d5PrivacyNoAdsT;

  /// D5 privacy: section text.
  ///
  /// In fr, this message translates to:
  /// **'Nous ne vendons pas tes données. Nos statistiques ne comptent que des nombres et des durées, jamais des noms, des numéros ou le contenu d’un CV.'**
  String get d5PrivacyNoAdsB;

  /// D5 privacy: section title.
  ///
  /// In fr, this message translates to:
  /// **'Tes droits (loi 18-07)'**
  String get d5PrivacyRightsT;

  /// D5 privacy: section text. ANPDP = Algerian data protection authority.
  ///
  /// In fr, this message translates to:
  /// **'Tu peux voir et corriger tes informations dans l’app, et supprimer ton compte à tout moment dans Réglages : tout est effacé. Pour toute question, écris-nous depuis l’onglet Aide. Tu peux aussi saisir l’ANPDP.'**
  String get d5PrivacyRightsB;

  /// D5 terms: section title.
  ///
  /// In fr, this message translates to:
  /// **'Le service'**
  String get d5TermsServiceT;

  /// D5 terms: section text.
  ///
  /// In fr, this message translates to:
  /// **'DebrJournya met en relation des étudiants et des employeurs. Nous ne sommes pas l’employeur : nous ne versons aucun salaire et ne fixons pas les conditions de travail.'**
  String get d5TermsServiceB;

  /// D5 terms: section title.
  ///
  /// In fr, this message translates to:
  /// **'Ton compte'**
  String get d5TermsAccountT;

  /// D5 terms: section text.
  ///
  /// In fr, this message translates to:
  /// **'Un compte par personne, avec des informations exactes. Un compte est soit étudiant, soit employeur. Tu es responsable de ce qui est fait avec ton compte.'**
  String get d5TermsAccountB;

  /// D5 terms: section title.
  ///
  /// In fr, this message translates to:
  /// **'Les annonces'**
  String get d5TermsPostsT;

  /// D5 terms: section text.
  ///
  /// In fr, this message translates to:
  /// **'Une annonce décrit un vrai travail, avec sa rémunération. Le bénévolat non rémunéré est réservé aux événements d’employeurs vérifiés. Un compte gratuit a au plus 3 annonces actives.'**
  String get d5TermsPostsB;

  /// D5 terms: section title.
  ///
  /// In fr, this message translates to:
  /// **'Le respect'**
  String get d5TermsRespectT;

  /// D5 terms: section text.
  ///
  /// In fr, this message translates to:
  /// **'Pas de numéro, d’e-mail ou de lien avant l’acceptation, pas de contenu offensant ou trompeur. Un contenu signalé par 3 personnes est masqué en attendant notre vérification.'**
  String get d5TermsRespectB;

  /// D5 terms: section title.
  ///
  /// In fr, this message translates to:
  /// **'Les missions'**
  String get d5TermsShiftsT;

  /// D5 terms: section text.
  ///
  /// In fr, this message translates to:
  /// **'Une candidature acceptée est un engagement. Après deux absences sans prévenir, les candidatures sont suspendues 30 jours.'**
  String get d5TermsShiftsB;

  /// D5 terms: section title.
  ///
  /// In fr, this message translates to:
  /// **'Responsabilités'**
  String get d5TermsLawT;

  /// D5 terms: section text.
  ///
  /// In fr, this message translates to:
  /// **'L’accord de travail est conclu entre l’étudiant et l’employeur, selon le droit algérien. Nous pouvons suspendre un compte qui ne respecte pas ces conditions. Si elles changent, l’app te le dira.'**
  String get d5TermsLawB;

  /// D2 row: opens D5 on « Aide».
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get d2Help;

  /// D2 section label above Aide / Confidentialité / CGU (shown uppercase).
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get d2About;

  /// F4: C3 title when editing a published post.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’annonce'**
  String get c3EditTitle;

  /// F4: tapping another type while editing.
  ///
  /// In fr, this message translates to:
  /// **'Le type d’une annonce publiée ne change pas.'**
  String get c3KindLocked;

  /// F4: save refused, an applicant is already accepted.
  ///
  /// In fr, this message translates to:
  /// **'Quelqu’un est déjà accepté : les dates, les horaires et la rémunération ne changent plus.'**
  String get c3LockedAfterAccept;

  /// F4: save refused, fewer places than accepted people.
  ///
  /// In fr, this message translates to:
  /// **'Déjà {count} acceptés : garde au moins {count} places.'**
  String c3PlacesBelowAccepted(int count);

  /// F4: save refused, the post was closed.
  ///
  /// In fr, this message translates to:
  /// **'Cette annonce est clôturée : elle ne peut plus changer.'**
  String get c3EditClosed;

  /// C5 bottom button: edit the post (F4).
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get c5Edit;

  /// C5 notice after F4 save.
  ///
  /// In fr, this message translates to:
  /// **'Annonce mise à jour.'**
  String get c5Saved;

  /// E1 tab title.
  ///
  /// In fr, this message translates to:
  /// **'Mon CV'**
  String get cvTitle;

  /// E1 card title at 100 %.
  ///
  /// In fr, this message translates to:
  /// **'Ton CV est complet'**
  String get cvComplete;

  /// E1 card title from 60 %.
  ///
  /// In fr, this message translates to:
  /// **'Ton CV est presque complet'**
  String get cvAlmost;

  /// E1 card title below 60 %.
  ///
  /// In fr, this message translates to:
  /// **'Ton CV prend forme'**
  String get cvStarting;

  /// E1 card hint: certificates missing.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute tes certificats pour l’améliorer.'**
  String get cvHintInterests;

  /// E1 card hint: no experience yet.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute une expérience pour l’améliorer.'**
  String get cvHintExperience;

  /// E1 card hint: no skills.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute tes compétences pour l’améliorer.'**
  String get cvHintSkills;

  /// E1 card hint at 100 %.
  ///
  /// In fr, this message translates to:
  /// **'Exporte-le et partage-le quand tu veux.'**
  String get cvHintDone;

  /// E1 ring: completeness.
  ///
  /// In fr, this message translates to:
  /// **'{percent} %'**
  String cvPercent(int percent);

  /// E1 main button: opens E3.
  ///
  /// In fr, this message translates to:
  /// **'Créer mon CV'**
  String get cvCreate;

  /// E1 button: edit the profile (B1–B3).
  ///
  /// In fr, this message translates to:
  /// **'Mes infos'**
  String get cvMyInfo;

  /// E1 section label (shown uppercase).
  ///
  /// In fr, this message translates to:
  /// **'Rempli automatiquement'**
  String get cvAutoFilled;

  /// E1 checklist row.
  ///
  /// In fr, this message translates to:
  /// **'Infos personnelles'**
  String get cvItemPersonal;

  /// E1 checklist row; school = university.
  ///
  /// In fr, this message translates to:
  /// **'Formation · {school}'**
  String cvItemEducation(String school);

  /// E1 checklist row, no university yet.
  ///
  /// In fr, this message translates to:
  /// **'Formation'**
  String get cvItemEducationEmpty;

  /// E1 checklist row: experiences (DebrJournya ones + added).
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Expériences} =1{1 expérience via DebrJournya} other{{count} expériences via DebrJournya}}'**
  String cvItemExperiences(int count);

  /// E1 checklist row.
  ///
  /// In fr, this message translates to:
  /// **'{skills} compétences · {languages} langues'**
  String cvItemSkills(int skills, int languages);

  /// E1 checklist row and E3 section.
  ///
  /// In fr, this message translates to:
  /// **'Certificats et centres d’intérêt'**
  String get cvItemInterests;

  /// E1 checklist: add what is missing.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get cvAdd;

  /// E1 when the profile is not set up.
  ///
  /// In fr, this message translates to:
  /// **'Complète ton profil pour créer ton CV.'**
  String get cvNeedsProfile;

  /// E1 button when the profile is not set up.
  ///
  /// In fr, this message translates to:
  /// **'Compléter mon profil'**
  String get cvCompleteProfile;

  /// E3 title.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu du CV'**
  String get cvPreviewTitle;

  /// E3 top right: changes are kept on the phone.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré'**
  String get cvSaved;

  /// E3 hint above the CV.
  ///
  /// In fr, this message translates to:
  /// **'Touche une section pour la modifier.'**
  String get cvTapToEdit;

  /// E3 button: opens E4.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get cvExport;

  /// E3 round button tooltip / sheet title: FR or AR.
  ///
  /// In fr, this message translates to:
  /// **'Langue du CV'**
  String get cvLanguage;

  /// CV section title.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get cvSectionProfile;

  /// CV section title.
  ///
  /// In fr, this message translates to:
  /// **'Formation'**
  String get cvSectionEducation;

  /// CV section title.
  ///
  /// In fr, this message translates to:
  /// **'Expérience'**
  String get cvSectionExperience;

  /// CV section title.
  ///
  /// In fr, this message translates to:
  /// **'Bénévolat'**
  String get cvSectionVolunteering;

  /// CV section title.
  ///
  /// In fr, this message translates to:
  /// **'Compétences et langues'**
  String get cvSectionSkills;

  /// CV tag on an experience found through the app.
  ///
  /// In fr, this message translates to:
  /// **'via DebrJournya'**
  String get cvViaApp;

  /// CV: a recurring job still going, date = month year.
  ///
  /// In fr, this message translates to:
  /// **'depuis {date}'**
  String cvSince(String date);

  /// CV: education still going.
  ///
  /// In fr, this message translates to:
  /// **'en cours'**
  String get cvOngoing;

  /// E3: a section with nothing in it.
  ///
  /// In fr, this message translates to:
  /// **'Rien pour l’instant.'**
  String get cvEmptySection;

  /// E3 sheet title: the summary.
  ///
  /// In fr, this message translates to:
  /// **'Ton profil en quelques mots'**
  String get cvEditSummary;

  /// E3 sheet title.
  ///
  /// In fr, this message translates to:
  /// **'Certificats et centres d’intérêt'**
  String get cvEditInterests;

  /// E3 interests box hint.
  ///
  /// In fr, this message translates to:
  /// **'Permis B, secourisme, photo, football…'**
  String get cvInterestsHint;

  /// E3 sheet title: experiences added by hand.
  ///
  /// In fr, this message translates to:
  /// **'Tes autres expériences'**
  String get cvEditExperiences;

  /// E3 experiences sheet note.
  ///
  /// In fr, this message translates to:
  /// **'Celles trouvées via DebrJournya s’ajoutent toutes seules.'**
  String get cvExperiencesNote;

  /// E3 add experience: title label.
  ///
  /// In fr, this message translates to:
  /// **'Intitulé'**
  String get cvExpTitle;

  /// E3 add experience: title hint.
  ///
  /// In fr, this message translates to:
  /// **'Soutien scolaire en maths'**
  String get cvExpTitleHint;

  /// E3 add experience: place label.
  ///
  /// In fr, this message translates to:
  /// **'Où'**
  String get cvExpPlace;

  /// E3 add experience: place hint.
  ///
  /// In fr, this message translates to:
  /// **'Cours particuliers'**
  String get cvExpPlaceHint;

  /// E3 add experience: period label.
  ///
  /// In fr, this message translates to:
  /// **'Quand'**
  String get cvExpPeriod;

  /// E3 add experience: period hint.
  ///
  /// In fr, this message translates to:
  /// **'2024 – 2026'**
  String get cvExpPeriodHint;

  /// E3 add experience: volunteering checkbox.
  ///
  /// In fr, this message translates to:
  /// **'Bénévolat'**
  String get cvExpVolunteer;

  /// E3 add experience button.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter cette expérience'**
  String get cvExpAdd;

  /// E3: remove an experience (tooltip).
  ///
  /// In fr, this message translates to:
  /// **'Retirer {title}'**
  String cvExpRemove(String title);

  /// E3 sheet: education / skills / header come from the profile.
  ///
  /// In fr, this message translates to:
  /// **'Ces infos viennent de ton profil.'**
  String get cvEditFromProfile;

  /// E3 sheet button: opens the profile edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier mon profil'**
  String get cvOpenProfile;

  /// E4 title.
  ///
  /// In fr, this message translates to:
  /// **'Ton CV est prêt'**
  String get cvReady;

  /// E4 while the PDF is made.
  ///
  /// In fr, this message translates to:
  /// **'Création du PDF…'**
  String get cvMaking;

  /// E4 file line.
  ///
  /// In fr, this message translates to:
  /// **'{name} · {pages, plural, =1{1 page} other{{pages} pages}} · {size} Ko'**
  String cvFileInfo(String name, int pages, int size);

  /// E4 main button: share sheet (WhatsApp, e-mail, Files…).
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get cvShare;

  /// E4 line under the share button.
  ///
  /// In fr, this message translates to:
  /// **'Envoie-le par WhatsApp ou e-mail, ou enregistre-le dans Fichiers.'**
  String get cvShareText;

  /// E4 toggle title.
  ///
  /// In fr, this message translates to:
  /// **'CV par défaut'**
  String get cvDefault;

  /// E4 toggle text.
  ///
  /// In fr, this message translates to:
  /// **'Joint automatiquement à tes candidatures.'**
  String get cvDefaultText;

  /// E4 privacy note.
  ///
  /// In fr, this message translates to:
  /// **'Généré sur ton téléphone. Tes données ne sont pas envoyées pour créer le PDF.'**
  String get cvOnPhone;

  /// E4: building the PDF failed.
  ///
  /// In fr, this message translates to:
  /// **'Le PDF n’a pas pu être créé. Réessaie.'**
  String get cvFailed;

  /// E4 retry button.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get cvRetry;

  /// F6: section label on B9 and C7 above the joined CV.
  ///
  /// In fr, this message translates to:
  /// **'CV joint'**
  String get cvAttached;

  /// F6: name of a CV written in French (B9 option, C7 card).
  ///
  /// In fr, this message translates to:
  /// **'CV · Français'**
  String get cvNameFr;

  /// F6: name of a CV written in Arabic (B9 option, C7 card).
  ///
  /// In fr, this message translates to:
  /// **'CV · Arabe'**
  String get cvNameAr;

  /// B9: under the CV option when « CV par défaut » is on: what the employer gets.
  ///
  /// In fr, this message translates to:
  /// **'Sans ton numéro ni ton e-mail · par défaut'**
  String get b9CvText;

  /// B9: under the CV option when « CV par défaut » is off.
  ///
  /// In fr, this message translates to:
  /// **'Sans ton numéro ni ton e-mail'**
  String get b9CvTextPlain;

  /// B9: the option that sends the application without a CV.
  ///
  /// In fr, this message translates to:
  /// **'Ne pas joindre de CV'**
  String get b9CvNone;

  /// B9: under « Ne pas joindre de CV ».
  ///
  /// In fr, this message translates to:
  /// **'L’employeur verra seulement ton profil.'**
  String get b9CvNoneText;

  /// C7: under the joined CV: it has no phone or e-mail before acceptance.
  ///
  /// In fr, this message translates to:
  /// **'Coordonnées partagées après acceptation'**
  String get c7CvInfo;

  /// C7: button opening the joined CV.
  ///
  /// In fr, this message translates to:
  /// **'Voir'**
  String get c7CvView;

  /// C7 → CV: title of the read-only CV an employer opens.
  ///
  /// In fr, this message translates to:
  /// **'CV de {name}'**
  String c7CvTitle(String name);

  /// F6: spoken label of the badge on « Candidatures »: decisions not seen yet.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 nouvelle réponse} other{{count} nouvelles réponses}}'**
  String navApplicationsNew(int count);

  /// E1: section label of the uploaded-CV card (second option next to the CV the app builds).
  ///
  /// In fr, this message translates to:
  /// **'Ton propre CV (PDF)'**
  String get cvFileSection;

  /// E1 « CV importé » card title when no file was uploaded yet.
  ///
  /// In fr, this message translates to:
  /// **'Importer mon CV'**
  String get cvFileEmptyTitle;

  /// E1 « CV importé » card text when no file was uploaded yet.
  ///
  /// In fr, this message translates to:
  /// **'Tu as déjà un CV ? Ajoute-le en PDF (5 Mo max) pour le joindre à tes candidatures.'**
  String get cvFileEmptyText;

  /// E1 « CV importé »: button that opens the file picker.
  ///
  /// In fr, this message translates to:
  /// **'Importer un PDF'**
  String get cvFileImport;

  /// E1 « CV importé »: button to pick another PDF.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer'**
  String get cvFileReplace;

  /// E1 « CV importé »: button to delete the uploaded PDF.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get cvFileRemove;

  /// E1 « CV importé » card text under the file name.
  ///
  /// In fr, this message translates to:
  /// **'PDF importé, prêt à joindre à tes candidatures.'**
  String get cvFileReady;

  /// E1 « CV importé »: warning that the uploaded file is shared as it is.
  ///
  /// In fr, this message translates to:
  /// **'L’employeur voit ce fichier tel quel, coordonnées comprises.'**
  String get cvFileWarning;

  /// E1 notice after the PDF was uploaded.
  ///
  /// In fr, this message translates to:
  /// **'CV importé.'**
  String get cvFileUploaded;

  /// E1 notice after the uploaded PDF was deleted.
  ///
  /// In fr, this message translates to:
  /// **'CV importé supprimé.'**
  String get cvFileRemoved;

  /// E1 notice: the picked file is over 5 MB.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier dépasse 5 Mo.'**
  String get cvFileTooBig;

  /// E1 notice: the picked file is not a PDF.
  ///
  /// In fr, this message translates to:
  /// **'Choisis un fichier PDF.'**
  String get cvFileNotPdf;

  /// C7 → CV: file name of an applicant's uploaded PDF in the share sheet.
  ///
  /// In fr, this message translates to:
  /// **'CV {name}.pdf'**
  String cvFileShareName(String name);

  /// C7: name of the CV card when the student joined their uploaded PDF.
  ///
  /// In fr, this message translates to:
  /// **'CV importé (PDF)'**
  String get cvNameFile;

  /// B9: option to join the uploaded PDF instead of the built CV.
  ///
  /// In fr, this message translates to:
  /// **'Mon CV importé'**
  String get b9CvFileTitle;

  /// B9: description of the uploaded-PDF option ({name} = file name).
  ///
  /// In fr, this message translates to:
  /// **'{name} · envoyé tel quel'**
  String b9CvFileText(String name);

  /// C7: line under « CV importé (PDF) ».
  ///
  /// In fr, this message translates to:
  /// **'Fichier PDF envoyé par l’étudiant'**
  String get c7CvFileInfo;

  /// C7 → CV, uploaded PDF: text above « Ouvrir le PDF ».
  ///
  /// In fr, this message translates to:
  /// **'L’étudiant a joint son propre CV en PDF. Ouvre-le pour le lire, l’enregistrer ou l’imprimer.'**
  String get c7CvFileText;

  /// C7 → CV, uploaded PDF: button opening it in the system sheet.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le PDF'**
  String get c7CvFileOpen;

  /// C7 → CV: the uploaded PDF could not be downloaded (removed or not allowed).
  ///
  /// In fr, this message translates to:
  /// **'Ce CV n’est plus disponible.'**
  String get c7CvOpenFailed;

  /// C5 row title opening C8.
  ///
  /// In fr, this message translates to:
  /// **'Candidats suggérés'**
  String get c5Suggested;

  /// C5 row subtitle: number of students C8 suggests.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun étudiant disponible pour l’instant} =1{1 étudiant disponible qui correspond} other{{count} étudiants disponibles qui correspondent}}'**
  String c5SuggestedCount(int count);

  /// C5 « Candidats suggérés » subtitle while the count loads.
  ///
  /// In fr, this message translates to:
  /// **'Étudiants disponibles près de toi'**
  String get c5SuggestedLoading;

  /// C8 top bar title.
  ///
  /// In fr, this message translates to:
  /// **'Suggestions'**
  String get c8Title;

  /// C8 lead under the title.
  ///
  /// In fr, this message translates to:
  /// **'Étudiants libres sur tes créneaux, à moins de 30 km, classés par correspondance.'**
  String get c8Lead;

  /// C8 card button.
  ///
  /// In fr, this message translates to:
  /// **'Inviter à postuler'**
  String get c8Invite;

  /// C8 card state once invited.
  ///
  /// In fr, this message translates to:
  /// **'Invitation envoyée'**
  String get c8Invited;

  /// C8 notice after inviting ({name} = « Lina B. »). No final full stop: the short name already ends with one.
  ///
  /// In fr, this message translates to:
  /// **'Invitation envoyée à {name}'**
  String c8InviteSent(String name);

  /// C8 card: the student's free moments on the post's slots ({slots} = « sam. & dim. matin »).
  ///
  /// In fr, this message translates to:
  /// **'Libre {slots}'**
  String c8Free(String slots);

  /// C8 empty state title.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de suggestion'**
  String get c8EmptyTitle;

  /// C8 empty state text.
  ///
  /// In fr, this message translates to:
  /// **'Aucun étudiant libre sur ces créneaux à moins de 30 km pour l’instant. Ton annonce reste visible dans le fil.'**
  String get c8EmptyText;

  /// D2 (student): switch to appear in employers' « Candidats suggérés ».
  ///
  /// In fr, this message translates to:
  /// **'Visible par les employeurs'**
  String get d2Visible;

  /// D2 (student): one line under « Visible par les employeurs ».
  ///
  /// In fr, this message translates to:
  /// **'Ils peuvent t’inviter à postuler'**
  String get d2VisibleText;

  /// B10 invitation card header ({employer} = business name).
  ///
  /// In fr, this message translates to:
  /// **'{employer} t’invite à postuler'**
  String b10InvitedBy(String employer);

  /// B10 invitation card button opening the post (B7).
  ///
  /// In fr, this message translates to:
  /// **'Voir l’offre'**
  String get b10InvitationSee;

  /// A5 title after sign-up: a confirmation link was e-mailed (Firebase sends links, not codes).
  ///
  /// In fr, this message translates to:
  /// **'Vérifie ta boîte mail'**
  String get linkTitleSignUp;

  /// A5 title after « Mot de passe oublié »: a reset link was e-mailed.
  ///
  /// In fr, this message translates to:
  /// **'Lien envoyé'**
  String get linkTitleRecovery;

  /// A5 title after « Changer d’e-mail »: a link went to the new address.
  ///
  /// In fr, this message translates to:
  /// **'Confirme ta nouvelle adresse'**
  String get linkTitleEmailChange;

  /// A5 text after sign-up; email address (kept left to right).
  ///
  /// In fr, this message translates to:
  /// **'On t’a envoyé un lien à {email}. Ouvre-le pour activer ton compte, puis reviens ici.'**
  String linkLeadSignUp(String email);

  /// A5 text after « Mot de passe oublié »; the new password is chosen on the page the link opens.
  ///
  /// In fr, this message translates to:
  /// **'Ouvre le lien envoyé à {email} pour choisir un nouveau mot de passe, puis connecte-toi avec.'**
  String linkLeadRecovery(String email);

  /// A5 text after « Changer d’e-mail »: the address changes when the link is opened, then the user signs in again.
  ///
  /// In fr, this message translates to:
  /// **'Ouvre le lien envoyé à {email}. Ton adresse changera alors : reconnecte-toi avec la nouvelle.'**
  String linkLeadEmailChange(String email);

  /// A5 link back to the e-mail form.
  ///
  /// In fr, this message translates to:
  /// **'Changer d’adresse'**
  String get linkChangeEmail;

  /// A5 hint under the text: the e-mail may be in the spam folder.
  ///
  /// In fr, this message translates to:
  /// **'Rien reçu ? Regarde dans les spams.'**
  String get linkSpamHint;

  /// A5 countdown before the e-mail can be sent again; time like 0:42.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer l’e-mail dans {time}'**
  String linkResendIn(String time);

  /// A5 action once the countdown is over.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer l’e-mail'**
  String get linkResend;

  /// A5 main button after sign-up: checks that the link was opened.
  ///
  /// In fr, this message translates to:
  /// **'J’ai confirmé mon adresse'**
  String get linkConfirmed;

  /// A5 main button after « Mot de passe oublié ».
  ///
  /// In fr, this message translates to:
  /// **'Retour à la connexion'**
  String get linkBackToSignIn;

  /// A5 main button after « Changer d’e-mail ».
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get linkDone;

  /// A5 notice: « J’ai confirmé » was tapped before the link was opened.
  ///
  /// In fr, this message translates to:
  /// **'Ton adresse n’est pas encore confirmée. Ouvre le lien reçu par e-mail.'**
  String get linkNotYet;

  /// A5, only when the app runs on fake data (no e-mail is sent).
  ///
  /// In fr, this message translates to:
  /// **'Aperçu sans serveur : aucun e-mail n’est envoyé, appuie sur « J’ai confirmé mon adresse ».'**
  String get linkPreviewHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
