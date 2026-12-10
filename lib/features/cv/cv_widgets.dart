import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/text/direction.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import 'domain/cv.dart';

/// Parts of the CV that E3 opens for editing.
enum CvSection {
  header,
  profile,
  education,
  experience,
  volunteering,
  skills,
  interests,
}

/// E3: the CV as it will print, on white paper in both themes (like the A2
/// CV sheet). Each part is a button ([onSection]); parts with nothing in them
/// still show, so they can be filled in. Without [onSection] (an employer
/// reading a joined CV, F6) nothing is tappable and empty parts are left out.
class CvSheet extends StatelessWidget {
  const CvSheet({super.key, required this.cv, this.onSection});

  final CvContent cv;
  final ValueChanged<CvSection>? onSection;

  static const _headerPadding = EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16);
  static const _bodyPadding = EdgeInsetsDirectional.fromSTEB(8, 10, 8, 14);
  static const _avatar = 52.0;
  static const _avatarGap = 12.0;

  @override
  Widget build(BuildContext context) {
    // The paper stays white: its text keeps the light theme's colours.
    const c = AppColors.light;
    final type = AppTypography(c);
    final l = lookupAppLocalizations(Locale(cv.language));
    final white = type.body.copyWith(color: c.onPrimary);
    final page = cv.rtl ? TextDirection.rtl : TextDirection.ltr;
    final edit = onSection;
    final readOnly = edit == null;
    VoidCallback? tap(CvSection section) =>
        edit == null ? null : () => edit(section);
    // Text the student wrote keeps its own direction but lines up with the
    // CV's start side (a French summary on an Arabic CV hugs the right).
    TextAlign own(String text) => (textDirectionOf(text) ?? page) == page
        ? TextAlign.start
        : TextAlign.end;

    Widget experiences(List<CvExperience> list) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.isEmpty) Text(l.cvEmptySection, style: type.meta),
        for (final e in list)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: Space.sm),
            child: _Line(
              title: e.title,
              detail: [
                e.place,
                e.period,
              ].where((s) => s.isNotEmpty).join(' · '),
              tag: e.viaApp ? l.cvViaApp : null,
            ),
          ),
      ],
    );

    return Directionality(
      textDirection: cv.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.paper,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.button)),
          boxShadow: [
            BoxShadow(
              color: context.colors.shadow,
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.button)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: c.primary,
                child: InkWell(
                  onTap: tap(CvSection.header),
                  child: Padding(
                    padding: _headerPadding,
                    child: Row(
                      children: [
                        Container(
                          width: _avatar,
                          height: _avatar,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.blueTile,
                            shape: BoxShape.circle,
                          ),
                          child: Text(cv.initials, style: type.tileLabel),
                        ),
                        const SizedBox(width: _avatarGap),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cv.name,
                                style: type.cardTitle.copyWith(
                                  color: c.onPrimary,
                                ),
                              ),
                              if (cv.contact.isNotEmpty)
                                Text(
                                  // Each part keeps its own direction (a
                                  // phone stays 0661 23 45 67 in Arabic).
                                  cv.contactParts.map(isolate).join(' · '),
                                  style: white.copyWith(
                                    fontSize: type.meta.fontSize,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: _bodyPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!readOnly || cv.summary.isNotEmpty)
                      _Section(
                        title: l.cvSectionProfile,
                        onTap: tap(CvSection.profile),
                        child: Text(
                          cv.summary.isEmpty ? l.cvEmptySection : cv.summary,
                          textDirection: textDirectionOf(cv.summary),
                          textAlign: own(cv.summary),
                          style: cv.summary.isEmpty ? type.meta : type.body,
                        ),
                      ),
                    _Section(
                      title: l.cvSectionEducation,
                      onTap: tap(CvSection.education),
                      child: _Line(
                        title: cv.educationTitle,
                        detail: cv.educationDetail,
                      ),
                    ),
                    if (!readOnly || cv.experiences.isNotEmpty)
                      _Section(
                        title: l.cvSectionExperience,
                        onTap: tap(CvSection.experience),
                        child: experiences(cv.experiences),
                      ),
                    if (cv.volunteering.isNotEmpty)
                      _Section(
                        title: l.cvSectionVolunteering,
                        onTap: tap(CvSection.volunteering),
                        child: experiences(cv.volunteering),
                      ),
                    _Section(
                      title: l.cvSectionSkills,
                      onTap: tap(CvSection.skills),
                      child: Text(
                        [
                          cv.skills,
                          cv.languages,
                        ].where((s) => s.isNotEmpty).join('\n'),
                        style: type.body,
                      ),
                    ),
                    if (!readOnly || cv.interests.isNotEmpty)
                      _Section(
                        title: l.cvItemInterests,
                        onTap: tap(CvSection.interests),
                        child: Text(
                          cv.interests.isEmpty
                              ? l.cvEmptySection
                              : cv.interests,
                          textDirection: textDirectionOf(cv.interests),
                          textAlign: own(cv.interests),
                          style: cv.interests.isEmpty ? type.meta : type.body,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.onTap,
    required this.child,
  });

  final String title;
  final VoidCallback? onTap;
  final Widget child;

  static const _padding = EdgeInsetsDirectional.fromSTEB(8, 10, 8, 8);
  static const _ruleGap = 6.0;

  @override
  Widget build(BuildContext context) {
    const c = AppColors.light;
    final type = AppTypography(c);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.rowTile)),
        child: Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                rtl ? title : title.toUpperCase(),
                style: type.section.copyWith(color: c.brandAccent),
              ),
              const SizedBox(height: _ruleGap),
              Divider(height: 1, thickness: 1, color: c.line),
              const SizedBox(height: _ruleGap),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.title, required this.detail, this.tag});

  final String title;
  final String detail;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    const c = AppColors.light;
    final type = AppTypography(c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(title, style: type.fieldLabel),
            if (tag case final t?)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.greenSoft,
                  border: Border.all(color: c.brandAccent),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(Radii.pill),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: Space.sm,
                    vertical: 1,
                  ),
                  child: Text(t, style: type.tagSmall),
                ),
              ),
          ],
        ),
        if (detail.isNotEmpty) Text(detail, style: type.meta),
      ],
    );
  }
}

/// E1 / E4: a small drawing of the CV (name, headline, section names).
class CvThumbnail extends StatelessWidget {
  const CvThumbnail({super.key, required this.cv, this.width = 94});

  final CvContent cv;
  final double width;

  @override
  Widget build(BuildContext context) {
    const c = AppColors.light;
    final type = AppTypography(c);
    final l = lookupAppLocalizations(Locale(cv.language));
    final k = width / 94;
    final tiny = type.tagSmall.copyWith(fontSize: 4.6 * k);
    Widget bar(double f) => Container(
      margin: EdgeInsetsDirectional.only(top: 2.2 * k),
      height: 1.6 * k,
      width: (width - 12 * k) * f,
      color: c.sandTile,
    );
    Widget label(String s) => Padding(
      padding: EdgeInsetsDirectional.only(top: 6 * k),
      child: Text(
        s.toUpperCase(),
        style: tiny.copyWith(color: c.brandAccent),
        maxLines: 1,
      ),
    );
    return ExcludeSemantics(
      child: Directionality(
        textDirection: cv.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          width: width,
          height: width * 1.4,
          decoration: BoxDecoration(
            color: c.paper,
            borderRadius: BorderRadius.all(Radius.circular(2 * k)),
            boxShadow: [
              BoxShadow(
                color: context.colors.shadow,
                blurRadius: 10 * k,
                offset: Offset(0, 4 * k),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: c.primary,
                padding: EdgeInsetsDirectional.all(6 * k),
                child: Row(
                  children: [
                    Container(
                      width: 12 * k,
                      height: 12 * k,
                      decoration: BoxDecoration(
                        color: c.blueTile,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 4 * k),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cv.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tiny.copyWith(
                              color: c.onPrimary,
                              fontSize: 6 * k,
                            ),
                          ),
                          Text(
                            cv.headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tiny.copyWith(color: c.onPrimary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsetsDirectional.symmetric(horizontal: 6 * k),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label(l.cvSectionExperience),
                    bar(1),
                    bar(0.8),
                    bar(0.9),
                    label(l.cvSectionEducation),
                    bar(1),
                    bar(0.7),
                    label(l.cvSectionSkills),
                    bar(0.9),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// E1: completeness ring with the percentage in the middle.
class CvRing extends StatelessWidget {
  const CvRing({super.key, required this.percent, this.size = 76});

  final int percent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = AppLocalizations.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          percent / 100,
          track: c.sandTile,
          fill: c.brandAccent,
        ),
        child: Center(
          child: Text(l.cvPercent(percent), style: context.type.cardTitle),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, {required this.track, required this.fill});

  final double progress;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, 2 * math.pi, false, p..color = track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      p..color = fill,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.fill != fill;
}

/// Icon of an E1 checklist row: a filled check or a dashed empty circle.
class CvCheck extends StatelessWidget {
  const CvCheck({super.key, required this.done});

  final bool done;

  static const _size = 24.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.square(
      dimension: _size,
      child: done
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: c.brandAccent,
                shape: BoxShape.circle,
              ),
              child: Icon(LucideIcons.check, size: 14, color: c.onPrimary),
            )
          : CustomPaint(painter: _DashedCircle(c.textSecondary)),
    );
  }
}

class _DashedCircle extends CustomPainter {
  _DashedCircle(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color;
    final rect = (Offset.zero & size).deflate(1);
    const dashes = 12;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        rect,
        i * 2 * math.pi / dashes,
        math.pi / dashes,
        false,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCircle old) => old.color != color;
}
