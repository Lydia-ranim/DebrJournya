import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'page_notice.dart';

/// Page frame of the forms (B1–B3, C1, C3…): a fixed [header] (top bar,
/// step progress), the scrolling [children], an optional fixed [bottom]
/// bar, and the [notice] banner over the top.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.header,
    required this.children,
    this.bottom,
    this.notice,
    this.controller,
    this.topGap = Space.xxl,
  });

  final Widget header;
  final List<Widget> children;
  final Widget? bottom;
  final PageNotice? notice;
  final ScrollController? controller;

  /// Space between the header and the first child.
  final double topGap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: bottom == null,
              child: Stack(
                children: [
                  Column(
                    children: [
                      header,
                      Expanded(
                        child: SingleChildScrollView(
                          controller: controller,
                          padding: EdgeInsetsDirectional.fromSTEB(
                            Space.page,
                            topGap,
                            Space.page,
                            Space.xxl,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children,
                          ),
                        ),
                      ),
                    ],
                  ),
                  PageNoticeSlot(notice: notice),
                ],
              ),
            ),
          ),
          ?bottom,
        ],
      ),
    );
  }
}
