import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';

class BloodRequestCard extends StatelessWidget {
  final BloodRequestModel request;
  final VoidCallback? onTap;

  const BloodRequestCard({
    super.key,
    required this.request,
    this.onTap,
  });

  static const Color _black = Color(0xFF111111);
  static const Color _red = Color(0xFFFF4747);
  static const Color _subText = Color(0xFF6E6B6B);
  static const Color _cardBorder = Color(0xFFE5E5E5);
  static const Color _cardShadow = Color(0x0F000000);

  String? _amountLabel(BuildContext context) {
    final String value = request.amount?.trim() ?? '';
    if (value.isEmpty) return null;
    final int? n = int.tryParse(value);
    final String unit = n == 1 ? t(context, 'unit') : t(context, 'units');
    return '$value $unit';
  }

  @override
  Widget build(BuildContext context) {
    final String? dateLabel =
        request.dateLabel(Localizations.localeOf(context).languageCode);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _cardBorder, width: 1),
        boxShadow: const [
          BoxShadow(
            color: _cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Blood drop avatar badge
                Image.asset(
                  'assets/images/Icons/blood_drop_avatar.png',
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 14),
                // Card Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              request.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: _black,
                                height: 1.25,
                              ),
                            ),
                          ),
                          if (request.isUrgent) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _red,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                t(context, 'Urgent').toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (request.isDonor) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone,
                              size: 15,
                              color: _red,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              request.phone!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: _subText,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        if (request.hospitalName != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.local_hospital_outlined,
                                size: 15,
                                color: _red,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  request.hospitalName!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _subText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (dateLabel != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 15,
                                color: _red,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                dateLabel,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: _subText,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (_amountLabel(context) != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.water_drop_outlined,
                                size: 15,
                                color: _red,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _amountLabel(context)!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: _subText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
