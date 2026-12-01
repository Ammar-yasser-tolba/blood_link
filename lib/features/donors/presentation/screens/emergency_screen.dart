import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/directory_listing_model.dart';
import '../../../../features/auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../data/services/directory_service.dart';
import '../../../../features/auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/directory_listing_card.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';
import '../../../../features/chat/presentation/screens/chat_screen.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/utils/maps_launcher.dart';

/// Emergency SOS Center: one-tap national ambulance (123), quick-dial the
/// user's saved emergency contact, share-my-location via WhatsApp/SMS with
/// live GPS coordinates (free url_launcher links — no map SDK), and the
/// nearest blood banks from the real directory.
class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final TextEditingController _contactController = TextEditingController();
  bool _savingContact = false;
  bool _sharing = false;

  @override
  void dispose() {
    _contactController.dispose();
    super.dispose();
  }

  /// Live coordinates text for the share message. Falls back to the
  /// user's governorate when GPS is unavailable or permission denied —
  /// the message is never blocked.
  Future<String> _locationText() async {
    final String fallback =
        (context.read<UserProvider>().user.city ?? '').trim();
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return fallback.isEmpty ? 'unknown' : fallback;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return fallback.isEmpty ? 'unknown' : fallback;
      }
      final Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return '${pos.latitude.toStringAsFixed(5)},'
          '${pos.longitude.toStringAsFixed(5)}';
    } catch (e) {
      debugPrint('location unavailable: $e');
      return fallback.isEmpty ? 'unknown' : fallback;
    }
  }

  String _shareMessage(String location) {
    final UserModel user = context.read<UserProvider>().user;
    final String name = user.name.trim().isEmpty ? 'Someone' : user.name.trim();
    final String blood = (user.bloodGroup ?? '').trim();
    return 'Blood Link emergency — $name'
        '${blood.isEmpty ? '' : ' ($blood)'} needs help. '
        'My location: $location '
        '(https://maps.google.com/?q=${Uri.encodeComponent(location)})';
  }

  Future<void> _shareViaWhatsApp() async {
    // Synchronous guard: _locationText() can take seconds (GPS fix) —
    // a double-tap used to run it twice and stack two share intents.
    if (_sharing) return;
    _sharing = true;
    try {
      await _shareViaWhatsAppInner();
    } finally {
      _sharing = false;
    }
  }

  Future<void> _shareViaWhatsAppInner() async {
    final String location = await _locationText();
    if (!mounted) return;
    final Uri uri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(_shareMessage(location))}',
    );
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (mounted) _showLinkError();
      }
    } catch (_) {
      if (mounted) _showLinkError();
    }
  }

  Future<void> _shareViaSms() async {
    if (_sharing) return;
    _sharing = true;
    try {
      await _shareViaSmsInner();
    } finally {
      _sharing = false;
    }
  }

  Future<void> _shareViaSmsInner() async {
    final String location = await _locationText();
    if (!mounted) return;
    final Uri uri = Uri(
      scheme: 'sms',
      queryParameters: <String, String>{
        'body': _shareMessage(location),
      },
    );
    try {
      if (!await launchUrl(uri)) {
        if (mounted) _showLinkError();
      }
    } catch (_) {
      if (mounted) _showLinkError();
    }
  }

  void _showLinkError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t(context, 'Could not open the app.'))),
    );
  }

  Future<void> _saveEmergencyContact() async {
    // Sanitize to a dialable number: digits with an optional leading +.
    // The value is passed to the dialer and embedded in the QR payload,
    // so arbitrary text must never be stored.
    String phone = _contactController.text.trim();
    if (phone.isEmpty) return;
    final bool hasPlus = phone.startsWith('+');
    final String digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 6 || digits.length > 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Enter a valid phone number.'))),
      );
      return;
    }
    phone = '${hasPlus ? '+' : ''}$digits';
    // Synchronous re-entry check — the button's disabled state only
    // applies after the rebuild, so a same-frame double-tap fires two
    // writes without this.
    if (_savingContact) return;
    setState(() => _savingContact = true);
    bool ok = false;
    try {
      final UserProvider users = context.read<UserProvider>();
      ok = await UserService.updateField(
        users,
        field: 'emergencyPhone',
        value: phone,
      );
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _savingContact = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? t(context, 'Emergency contact saved.')
            : t(context, 'Could not save. Please try again.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final UserModel user = context.watch<UserProvider>().user;
    final List<DirectoryListingModel> banks = DirectoryService
        .bloodBanksFor((user.city ?? '').trim().isEmpty
            ? null
            : user.city)
        .take(4)
        .toList(growable: false);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(
              title: t(context, 'Emergency SOS'),
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: <Widget>[
                  // --- National ambulance hero ---
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(BlTheme.radiusCard),
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: <Color>[c.crimson, c.oxblood],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: c.onPrimary.withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.emergency_outlined,
                                  color: c.onPrimary, size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                t(context, 'Need urgent help?'),
                                style: tt.titleMedium?.copyWith(
                                  color: c.onPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          t(context,
                              'Call the national ambulance line — free, 24/7.'),
                          style: tt.bodySmall?.copyWith(
                            color: c.onPrimary.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 14),
                        BlButton(
                          label: '123 — ${t(context, 'Call Now')}',
                          onPressed: () =>
                              launchPhoneDialer(context, '123'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- Emergency contact ---
                  BlCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          t(context, 'Emergency contact'),
                          style: tt.titleSmall?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if ((user.emergencyPhone ?? '').trim().isNotEmpty ||
                            (user.emergencyContactName ?? '')
                                .trim()
                                .isNotEmpty)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              // T16: saved contact name shown with the number.
                              if ((user.emergencyContactName ?? '')
                                  .trim()
                                  .isNotEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    user.emergencyContactName!,
                                    style: tt.titleSmall?.copyWith(
                                      color: c.inkMuted,
                                    ),
                                  ),
                                ),
                              if ((user.emergencyPhone ?? '')
                                  .trim()
                                  .isNotEmpty)
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        user.emergencyPhone!,
                                        style: tt.titleMedium?.copyWith(
                                          color: c.ink,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    BlButton(
                                      label: t(context, 'Call'),
                                      variant: BlButtonVariant.secondary,
                                      height: 36,
                                      onPressed: () => launchPhoneDialer(
                                          context, user.emergencyPhone!),
                                    ),
                                  ],
                                )
                              // Name saved but no phone: the saved view
                              // used to hide the input entirely, making
                              // it impossible to ever add the number.
                              else ...<Widget>[
                                const SizedBox(height: 10),
                                BlTextField(
                                  controller: _contactController,
                                  label: t(context, 'Phone number'),
                                  keyboardType: TextInputType.phone,
                                ),
                                const SizedBox(height: 10),
                                BlButton(
                                  label: t(context, 'Save contact'),
                                  variant: BlButtonVariant.secondary,
                                  loading: _savingContact,
                                  onPressed: _savingContact
                                      ? null
                                      : _saveEmergencyContact,
                                ),
                              ],
                            ],
                          )
                        else ...<Widget>[
                          Text(
                            t(context,
                                'Save a contact we can call for you in an emergency.'),
                            style:
                                tt.bodySmall?.copyWith(color: c.inkMuted),
                          ),
                          const SizedBox(height: 10),
                          BlTextField(
                            controller: _contactController,
                            label: t(context, 'Phone number'),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 10),
                          BlButton(
                            label: t(context, 'Save contact'),
                            variant: BlButtonVariant.secondary,
                            loading: _savingContact,
                            onPressed:
                                _savingContact ? null : _saveEmergencyContact,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- Share my location ---
                  BlCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          t(context, 'Share my location'),
                          style: tt.titleSmall?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t(context,
                              'Sends your live coordinates to a contact via WhatsApp or SMS.'),
                          style:
                              tt.bodySmall?.copyWith(color: c.inkMuted),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: BlButton(
                                label: 'WhatsApp',
                                variant: BlButtonVariant.secondary,
                                onPressed: _shareViaWhatsApp,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: BlButton(
                                label: t(context, 'SMS'),
                                variant: BlButtonVariant.secondary,
                                onPressed: _shareViaSms,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // --- Nearest blood banks ---
                  Text(
                    // Banks are filtered by governorate, not sorted by
                    // distance — label says "in your area", not "near"
                    // (no geo sort exists to back a nearer claim).
                    '${t(context, 'Blood banks in your area').toUpperCase()} · ${(user.city ?? '').isEmpty ? t(context, 'All Egypt') : user.city!.toUpperCase()}',
                    style: tt.labelMedium?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  if (banks.isEmpty)
                    EmptyStateView(message: t(context, 'Nothing found'))
                  else
                    for (int i = 0; i < banks.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 12),
                      DirectoryListingCard(
                        item: banks[i],
                        onActionTap: () => AppNavigator.push(
                          context,
                          ChatScreen(
                            otherUserId:
                                'org_${banks[i].governorate}_${banks[i].title}',
                            otherName: banks[i].title,
                          ),
                        ),
                        onMapTap: () =>
                            launchDirectoryMaps(context, banks[i]),
                      ),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
