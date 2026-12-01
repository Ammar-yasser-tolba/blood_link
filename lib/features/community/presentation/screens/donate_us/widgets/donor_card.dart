import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';

/// One donor row on the Donate Us screen.
class DonorCard extends StatelessWidget {
  const DonorCard({
    super.key,
    required this.name,
    required this.phone,
    this.onTap,
  });

  final String name;
  final String phone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      label: '$name, $phone',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: c.divider, width: 1),
                  bottom: BorderSide(color: c.divider, width: 1),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  _DonorAvatar(name: name),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Align(
                          alignment: AlignmentDirectional.center,
                          child: Text(
                            name,
                            style: tt.titleSmall?.copyWith(
                              color: c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          phone,
                          style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonorAvatar extends StatelessWidget {
  const _DonorAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: c.avatarFallback,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.person,
        size: 30,
        color: c.hint,
        semanticLabel: '$name avatar placeholder',
      ),
    );
  }
}
