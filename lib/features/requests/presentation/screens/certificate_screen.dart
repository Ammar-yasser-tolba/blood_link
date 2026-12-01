import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/donation_record.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../donors/presentation/widgets/blood_drop.dart';

/// Donation certificate for one fulfilled donation record. Official
/// styling (double border, seal, blood drop) built entirely from theme
/// tokens so it renders correctly in both light and dark.
class CertificateScreen extends StatefulWidget {
  const CertificateScreen({super.key, required this.record});

  final DonationRecord record;

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  String _shareText(BuildContext context, String name, String group) {
    final DonationRecord record = widget.record;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final String date = record.createdAt != null
        ? formatDateLocalized(record.createdAt!, languageCode)
        : '';
    return [
      '🩸 ${t(context, 'Donation Certificate')} — Blood Link',
      '${t(context, 'Donor')}: $name',
      if (group.isNotEmpty)
        '${t(context, 'Blood group')}: $group',
      if ((record.hospitalName ?? '').isNotEmpty)
        '${t(context, 'Hospital')}: ${record.hospitalName}',
      if (date.isNotEmpty) '${t(context, 'Date')}: $date',
      if (record.requestTitle.isNotEmpty)
        '${t(context, 'Request')}: ${record.requestTitle}',
    ].join('\n');
  }

  /// Shares the certificate card as a PNG image (same capture pattern
  /// as the donor QR card).
  Future<void> _shareCardImage() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final RenderRepaintBoundary? boundary = _cardKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final ByteData? bytes =
          await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null || !mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[
            XFile.fromData(
              bytes.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'bloodlink_certificate.png',
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(t(context, 'Could not share the certificate.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final DonationRecord record = widget.record;
    final user = context.watch<UserProvider>().user;
    final String name = user.name.trim().isEmpty
        ? t(context, 'Donor')
        : user.name.trim();
    final String group = (record.bloodType ?? user.bloodGroup ?? '')
        .trim();
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final String date = record.createdAt != null
        ? formatDateLocalized(record.createdAt!, languageCode)
        : '';

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 110,
                child: Text(
                  label,
                  style: tt.labelMedium?.copyWith(color: c.hint),
                ),
              ),
              Expanded(
                child: Text(
                  value.isEmpty ? '—' : value,
                  style: tt.bodyLarge?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Donation Certificate')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: <Widget>[
                  // Certificate: outer frame + inner hairline border.
                  RepaintBoundary(
                    key: _cardKey,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        border: Border.all(color: c.crimson, width: 2),
                        borderRadius:
                            BorderRadius.circular(BlTheme.radiusCard + 6),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          border: Border.all(color: c.crimson.withValues(alpha: 0.4)),
                          borderRadius:
                              BorderRadius.circular(BlTheme.radiusCard + 4),
                        ),
                        child: BlCard(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                          child: Column(
                            children: <Widget>[
                              Text(
                                'BLOOD LINK',
                                style: tt.labelMedium?.copyWith(
                                  color: c.crimson,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                t(context, 'Donation Certificate'),
                                style: tt.titleLarge?.copyWith(
                                  color: c.ink,
                                  fontWeight: FontWeight.w800,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                t(context,
                                    'This certifies a life-saving blood donation'),
                                style:
                                    tt.bodySmall?.copyWith(color: c.hint),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: c.primarySoft,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: BloodDrop(
                                    width: 26,
                                    height: 34,
                                    color: c.crimson,
                                    label: group.isNotEmpty ? group : null,
                                    labelStyle: tt.labelSmall?.copyWith(
                                      color: c.onPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              row(t(context, 'Donor'), name),
                              if (group.isNotEmpty)
                                row(t(context, 'Blood group'), group),
                              if ((record.hospitalName ?? '').isNotEmpty)
                                row(t(context, 'Hospital'),
                                    record.hospitalName!),
                              if ((record.city ?? '').isNotEmpty)
                                row(t(context, 'Governorate'), record.city!),
                              if (date.isNotEmpty)
                                row(t(context, 'Date'), date),
                              if (record.requestTitle.isNotEmpty)
                                row(t(context, 'Request'),
                                    record.requestTitle),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  BlButton(
                    label: t(context, 'Share certificate'),
                    icon: Icons.share_outlined,
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(text: _shareText(context, name, group)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  BlButton(
                    label: t(context, 'Share as image'),
                    icon: Icons.image_outlined,
                    variant: BlButtonVariant.secondary,
                    loading: _sharing,
                    onPressed: _shareCardImage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
