import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';

/// F21: personal donor card with a QR code encoding the donor's blood
/// group, name and emergency contact — generated from the live profile.
/// The card can be shared as a PNG image through the system sheet.
class DonorQrCardScreen extends StatefulWidget {
  const DonorQrCardScreen({super.key});

  @override
  State<DonorQrCardScreen> createState() => _DonorQrCardScreenState();
}

class _DonorQrCardScreenState extends State<DonorQrCardScreen> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  /// T16: "Name · phone" for the emergency contact, falling back to the
  /// donor's own mobile when nothing is saved.
  static String _emergencyLabel(UserModel u) {
    final String name = (u.emergencyContactName ?? '').trim();
    final String phone =
        (u.emergencyPhone?.trim().isNotEmpty ?? false)
            ? u.emergencyPhone!.trim()
            : u.mobile;
    return name.isEmpty ? phone : '$name · $phone';
  }

  String _qrPayload(UserModel u) => <String>[
        'BloodLink Donor',
        'Name: ${u.name}',
        'Blood: ${u.bloodGroup ?? '-'}',
        'Emergency: ${_emergencyLabel(u)}',
      ].join('\n');

  Future<void> _shareCard() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final RenderObject? ro =
          _cardKey.currentContext?.findRenderObject();
      if (ro is! RenderRepaintBoundary) return;
      final ui.Image image = await ro.toImage(pixelRatio: 3);
      final ByteData? bytes =
          await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) return;
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[
            XFile.fromData(
              bytes.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'bloodlink_donor_card.png',
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint('share donor card failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(context, 'Could not share the card. Try again.')),
        ));
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final user = context.watch<UserProvider>().user;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'My donor card')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: <Widget>[
                  Center(
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: Container(
                        width: 320,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius:
                              BorderRadius.circular(BlTheme.radiusCard),
                          border: Border.all(color: c.fieldBorder),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: c.shadow,
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Icon(Icons.bloodtype,
                                    color: c.crimson, size: 22),
                                const SizedBox(width: 8),
                                Text(
                                  'BLOOD LINK',
                                  style: tt.labelLarge?.copyWith(
                                    color: c.crimson,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // QR encodes real profile data.
                            QrImageView(
                              data: _qrPayload(user),
                              version: QrVersions.auto,
                              size: 200,
                              backgroundColor: context.bl.onPrimary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              user.name.isEmpty ? '—' : user.name,
                              style: tt.titleMedium?.copyWith(
                                color: c.ink,
                                fontWeight: FontWeight.w800,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${t(context, 'Blood group')}: ${user.bloodGroup ?? '—'}',
                              style: tt.bodyMedium?.copyWith(
                                color: c.crimson,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${t(context, 'Emergency contact')}: ${_DonorQrCardScreenState._emergencyLabel(user)}',
                              style: tt.bodySmall?.copyWith(color: c.hint),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  BlButton(
                    label: t(context, 'Share card'),
                    icon: Icons.share_outlined,
                    loading: _sharing,
                    onPressed: _shareCard,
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
