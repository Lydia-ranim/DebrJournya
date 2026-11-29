import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// Spacing scale (pt), measured from the 390-pt-wide mockups.
abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;

  /// Horizontal margin of every screen.
  static const page = 20.0;

  /// Top margin of screens without a top bar (A3, A6…), below the safe area.
  static const pageTop = 36.0;

  /// Inner padding of an [AppCard], measured from its outer edge (the 1-pt
  /// border is drawn inside it).
  static const card = 23.0;

  /// Content cards in lists and summaries (B9, B10, D3, C6, C7).
  static const box = 18.0;
}

/// Corner radii (pt).
abstract final class Radii {
  static const card = 23.0;

  /// Content cards in lists and summaries (B9, B10, D3, C6, C7).
  static const box = 18.0;
  static const tile = 20.0;

  /// Small icon tile on a settings row (D2).
  static const rowTile = 10.0;
  static const field = 18.0;
  static const button = 16.0;
  static const pill = 999.0;
}

/// Fixed component sizes (pt).
abstract final class Sizes {
  /// Square icon tile on choice cards (A3, A6).
  static const tile = 64.0;

  /// Round "go" button on choice cards.
  static const roundButton = 44.0;

  /// Height of full-width buttons.
  static const button = 52.0;

  /// Icon tile on a settings row (D2).
  static const rowTile = 36.0;

  /// The signed-in person's initials on D2.
  static const avatar = 56.0;

  static const icon = 24.0;
  static const iconSmall = 20.0;
  static const border = 1.0;
}

/// Named text styles with their theme colours, from `context.type`.
/// Screens use these instead of building [TextStyle]s, so sizes and colours
/// stay consistent and dark mode comes for free.
class AppTypography {
  AppTypography(this._c);

  final AppColors _c;

  /// Big screen title ("Choisis ta langue", "Bienvenue !").
  TextStyle get display => appText(
    size: 28,
    weight: FontWeight.w800,
    height: 1.37,
    letterSpacing: -0.6,
    color: _c.textPrimary,
  );

  /// Intro text under a screen title.
  TextStyle get lead => appText(
    size: 15,
    weight: FontWeight.w500,
    height: 1.37,
    letterSpacing: -0.2,
    color: _c.textSecondary,
  );

  /// Card title ("Français", "Je recrute").
  TextStyle get cardTitle => appText(
    size: 22,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.3,
    color: _c.textPrimary,
  );

  /// Label of a small button inside a card (B10 « Voir le contact »).
  TextStyle get buttonSmall => action.copyWith(fontSize: 14.5);

  /// The link under a success page's button (« Continuer à chercher »).
  TextStyle get actionLarge => action.copyWith(fontSize: 16.4);

  /// F « Succès » title (C3 published, B9 sent).
  TextStyle get successTitle => cardTitle.copyWith(fontSize: 23.5);

  /// Text under a success title (F, B9 sent, D3). Measured 15.3 pt.
  TextStyle get successText => appText(
    size: 15.3,
    weight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.3,
    color: _c.textSecondary,
  );

  /// Title of a small summary card (D3 post).
  TextStyle get smallCardTitle => appText(
    size: 15.5,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.3,
    color: _c.textPrimary,
  );

  /// C7: the candidate's name.
  TextStyle get profileName => appText(
    size: 22.5,
    weight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.3,
    color: _c.textPrimary,
  );

  /// C7: the candidate's message, quoted.
  TextStyle get message => successText.copyWith(color: _c.textPrimary);

  /// Small tag in a list card (C6 skills, « Nouveau »).
  TextStyle get tagSmall => appText(
    size: 12.3,
    weight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.15,
    color: _c.textPrimary,
  );

  /// « Il y a 20 min » under a list card's lines (C6).
  TextStyle get timeAgo => appText(
    size: 12,
    weight: FontWeight.w500,
    height: 1.3,
    letterSpacing: -0.1,
    color: _c.textSecondary,
  );

  /// Small print under a page (D2 « version »).
  TextStyle get footnote => timeAgo;

  /// The signed-in person's name on D2 (wraps on two lines).
  TextStyle get accountName => appText(
    size: 17.5,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.35,
    color: _c.textPrimary,
  );

  /// Match pill inside a list card or a profile header (C6, C7).
  TextStyle get matchSmall => appText(
    size: 13,
    weight: FontWeight.w800,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// D3 « Candidature acceptée ! ».
  TextStyle get contactTitle => cardTitle.copyWith(fontSize: 25.5);

  /// D3: the revealed phone number.
  TextStyle get contactPhone => appText(
    size: 27,
    weight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// Card / list secondary text.
  TextStyle get body => appText(
    size: 15,
    weight: FontWeight.w500,
    height: 1.4,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  /// Hero title of a full-screen message (A2 slides).
  TextStyle get hero => appText(
    size: 28.5,
    weight: FontWeight.w800,
    height: 1.37,
    letterSpacing: -0.7,
    color: _c.textPrimary,
  );

  /// Larger lead paragraph under a hero title.
  TextStyle get leadLarge => appText(
    size: 16.3,
    weight: FontWeight.w500,
    height: 1.44,
    letterSpacing: -0.3,
    color: _c.textSecondary,
  );

  /// Lead paragraph at the top of a form step (B2, B3).
  TextStyle get formLead => appText(
    size: 15.3,
    weight: FontWeight.w500,
    height: 1.44,
    letterSpacing: -0.3,
    color: _c.textSecondary,
  );

  /// Label of filled buttons (colour set by the button).
  TextStyle get button => appText(
    size: 16.4,
    weight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.2,
    color: _c.onPrimary,
  );

  /// Plain text action in a header ("Passer").
  TextStyle get action => appText(
    size: 15.3,
    weight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// Label above a form field ("Numéro de mobile").
  TextStyle get fieldLabel => appText(
    size: 14.5,
    weight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// Text typed in a form field.
  TextStyle get input => appText(
    size: 16.3,
    weight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// Fixed prefix inside a field ("+213").
  TextStyle get inputPrefix => appText(
    size: 16.3,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// Error or hint line under a field (colour set by the caller).
  TextStyle get caption => appText(
    size: 13.3,
    weight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  /// Short paragraph next to a control (consent checkbox).
  TextStyle get control => appText(
    size: 14,
    weight: FontWeight.w500,
    height: 1.5,
    letterSpacing: -0.15,
    color: _c.textPrimary,
  );

  /// Message in a full-width status banner ("Pas de connexion").
  TextStyle get banner => appText(
    size: 14,
    weight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.2,
    color: _c.onPrimary,
  );

  /// One digit in a code box (A5).
  TextStyle get codeDigit => appText(
    size: 25,
    weight: FontWeight.w800,
    height: 1.2,
    color: _c.textPrimary,
  );

  /// Big letters inside an icon tile ("FR", "ع").
  TextStyle get tileLabel => appText(
    size: 22,
    weight: FontWeight.w800,
    height: 1.2,
    color: _c.textPrimary,
  );

  /// Centred title of a top bar ("Ton profil").
  TextStyle get topTitle => appText(
    size: 18,
    weight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.3,
    color: _c.textPrimary,
  );

  /// « Étape 1 sur 3 » and its percentage.
  TextStyle get stepLabel => appText(
    size: 14,
    weight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  /// Label of a selectable chip ("Arabe", "Caisse").
  TextStyle get chip => appText(
    size: 14.5,
    weight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// Small chip or pill text ("Service ×", "5 / 10", "87%").
  TextStyle get chipSmall => appText(
    size: 13.5,
    weight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.15,
    color: _c.textPrimary,
  );

  /// Text of a removable chip ("Service ×", B2).
  TextStyle get chipRemovable => appText(
    size: 13,
    weight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.15,
    color: _c.textPrimary,
  );

  /// Upper-case group label ("TYPE DE TRAVAIL").
  TextStyle get section => appText(
    size: 13.3,
    weight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0.6,
    color: _c.textSecondary,
  );

  /// Title inside an option card or a list row ("Temps partiel").
  TextStyle get optionTitle => appText(
    size: 16.5,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.3,
    color: _c.textPrimary,
  );

  /// Line under an option title ("Quelques heures par semaine", "8h–12h").
  TextStyle get optionText => appText(
    size: 13,
    weight: FontWeight.w500,
    height: 1.385,
    letterSpacing: -0.1,
    color: _c.textSecondary,
  );

  /// Title of a tab's main screen (« Mes annonces »).
  TextStyle get pageTitle => appText(
    size: 26.2,
    weight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.6,
    color: _c.textPrimary,
  );

  /// Line under a tab's title (« Café Ezzahra »).
  TextStyle get pageSubtitle => appText(
    size: 14.2,
    weight: FontWeight.w500,
    height: 1.4,
    letterSpacing: -0.2,
    color: _c.textSecondary,
  );

  /// Title of a post in a list (C4 card, feed preview).
  TextStyle get listTitle => appText(
    size: 16.5,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.3,
    color: _c.textPrimary,
  );

  /// Secondary line in a card (« Sam. & dim. · 8h–14h », « 2/4 pourvues »).
  TextStyle get meta => appText(
    size: 13.3,
    weight: FontWeight.w500,
    height: 1.3,
    letterSpacing: -0.2,
    color: _c.textSecondary,
  );

  /// Bold figure in a card line (« 12 candidats », « 1 500 DA / service »).
  TextStyle get metaStrong => appText(
    size: 15.5,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.25,
    color: _c.textPrimary,
  );

  /// Unselected option of a segmented control.
  TextStyle get segment => appText(
    size: 14.5,
    weight: FontWeight.w500,
    height: 1.2,
    letterSpacing: -0.2,
    color: _c.textSecondary,
  );

  /// Selected option of a segmented control.
  TextStyle get segmentSelected => appText(
    size: 14.5,
    weight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// Bottom navigation label.
  TextStyle get navLabel => appText(
    size: 12,
    weight: FontWeight.w500,
    height: 1.25,
    letterSpacing: -0.1,
    color: _c.textSecondary,
  );

  /// Bottom navigation label of the current tab.
  TextStyle get navLabelActive => appText(
    size: 12,
    weight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.1,
    color: _c.textPrimary,
  );

  /// Status pill (« Ouverte », « Mission »).
  TextStyle get pill => appText(
    size: 13.5,
    weight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.15,
    color: _c.textPrimary,
  );

  /// Explanation under the title of an empty, error or success state.
  TextStyle get stateText => appText(
    size: 14,
    weight: FontWeight.w500,
    height: 1.43,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  /// Big number of a stat card (C5 « 12 »).
  /// B7/B8 post title.
  TextStyle get detailTitle => appText(
    size: 28,
    weight: FontWeight.w800,
    height: 1.21,
    letterSpacing: -0.6,
    color: _c.textPrimary,
  );

  /// B7 pay: « 1 500 DA » and « / service ».
  TextStyle get detailPay => appText(
    size: 24.5,
    weight: FontWeight.w800,
    letterSpacing: -0.5,
    color: _c.textPrimary,
  );

  TextStyle get detailPayUnit => appText(
    size: 15.3,
    weight: FontWeight.w600,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  /// B7/B8 description.
  TextStyle get detailText => appText(
    size: 16.3,
    weight: FontWeight.w500,
    height: 1.41,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// B8 « Non rémunéré · Bénévolat » pill.
  TextStyle get unpaidTag => appText(
    size: 15.5,
    weight: FontWeight.w700,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// B8 « Ce que tu y gagnes » item title.
  TextStyle get gainTitle => appText(
    size: 15.5,
    weight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.3,
    color: _c.textPrimary,
  );

  /// B4 search box: typed text and its hint.
  TextStyle get search => appText(
    size: 14.8,
    weight: FontWeight.w600,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  TextStyle get searchHint => appText(
    size: 14.8,
    weight: FontWeight.w500,
    letterSpacing: -0.2,
    color: _c.textSecondary.withValues(alpha: 0.75),
  );

  /// B4 line under the categories (« Selon tes préférences… »).
  TextStyle get feedHint => appText(
    size: 13.5,
    weight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.2,
    color: _c.textSecondary,
  );

  /// B4 greeting: « Bonjour, » and the first name.
  TextStyle get greeting => appText(
    size: 14,
    weight: FontWeight.w500,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  TextStyle get greetingName => appText(
    size: 20,
    weight: FontWeight.w800,
    letterSpacing: -0.4,
    color: _c.textPrimary,
  );

  /// B4 underline tabs (« Pour toi » / « Tout »).
  TextStyle get tab => appText(
    size: 15.4,
    weight: FontWeight.w600,
    letterSpacing: -0.2,
    color: _c.textSecondary,
  );

  TextStyle get tabSelected => appText(
    size: 15.4,
    weight: FontWeight.w800,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  /// B4 category tile caption.
  TextStyle get categoryLabel => appText(
    size: 12.3,
    weight: FontWeight.w600,
    letterSpacing: -0.15,
    color: _c.textPrimary,
  );

  TextStyle get categoryLabelSelected => appText(
    size: 12.3,
    weight: FontWeight.w800,
    letterSpacing: -0.15,
    color: _c.textPrimary,
  );

  /// Feed card (B4): title, employer, body text and rows, tags, pay.
  TextStyle get postTitle => appText(
    size: 17.5,
    weight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.35,
    color: _c.textPrimary,
  );

  TextStyle get postEmployer => appText(
    size: 13.3,
    weight: FontWeight.w600,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  TextStyle get postText => appText(
    size: 14.6,
    weight: FontWeight.w500,
    height: 1.4,
    letterSpacing: -0.3,
    color: _c.textSecondary,
  );

  TextStyle get postTag => appText(
    size: 13.2,
    weight: FontWeight.w700,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  TextStyle get postPay => appText(
    size: 18.5,
    weight: FontWeight.w800,
    letterSpacing: -0.35,
    color: _c.textPrimary,
  );

  TextStyle get postPayUnit => appText(
    size: 13.5,
    weight: FontWeight.w600,
    letterSpacing: -0.15,
    color: _c.textSecondary,
  );

  /// Match pill (« 87% »).
  TextStyle get match => appText(
    size: 15,
    weight: FontWeight.w800,
    letterSpacing: -0.2,
    color: _c.textPrimary,
  );

  TextStyle get statValue => appText(
    size: 24,
    weight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.5,
    color: _c.textPrimary,
  );
}

extension AppTypographyX on BuildContext {
  AppTypography get type => AppTypography(colors);
}
