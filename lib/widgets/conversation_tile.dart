import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../models/conversation_model.dart';

/// One conversation row: avatar, name, unread badge, time, message preview
/// and an indented divider underneath.
class ConversationTile extends StatelessWidget {
  final ConversationModel conversation;
  final VoidCallback onTap;

  const ConversationTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.screenPadding,
                vertical: AppDimens.conversationVerticalPadding,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _ConversationAvatar(conversation: conversation),
                  const SizedBox(width: AppDimens.conversationGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      conversation.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.conversationTitle,
                                    ),
                                  ),
                                  if (conversation.unreadCount > 0) ...[
                                    const SizedBox(width: AppDimens.sm),
                                    _UnreadBadge(
                                      count: conversation.unreadCount,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: AppDimens.sm),
                            Text(
                              conversation.time,
                              style: AppTextStyles.conversationTime,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimens.xs),
                        Text(
                          conversation.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.conversationSubtitle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsetsDirectional.only(
                start: AppDimens.screenPadding +
                    AppDimens.avatarSize +
                    AppDimens.conversationGap,
                end: AppDimens.screenPadding,
              ),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.fieldBorder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationAvatar extends StatelessWidget {
  final ConversationModel conversation;

  const _ConversationAvatar({required this.conversation});

  @override
  Widget build(BuildContext context) {
    if (conversation.isAdmin) {
      return Container(
        width: AppDimens.avatarSize,
        height: AppDimens.avatarSize,
        decoration: const BoxDecoration(
          color: AppColors.adminAvatarBackground,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.bloodtype,
          size: 26,
          color: AppColors.primary,
        ),
      );
    }

    if (conversation.avatarAsset != null) {
      return ClipOval(
        child: Image.asset(
          conversation.avatarAsset!,
          width: AppDimens.avatarSize,
          height: AppDimens.avatarSize,
          fit: BoxFit.cover,
        ),
      );
    }

    // No photo asset exists yet: neutral placeholder.
    return Container(
      width: AppDimens.avatarSize,
      height: AppDimens.avatarSize,
      decoration: const BoxDecoration(
        color: AppColors.avatarPlaceholderBackground,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.person,
        size: 28,
        color: AppColors.hint,
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  final int count;

  const _UnreadBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppDimens.badgeSize,
      height: AppDimens.badgeSize,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          height: 1,
        ),
      ),
    );
  }
}
