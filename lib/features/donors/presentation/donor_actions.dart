import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../auth/data/services/user_service.dart';
import '../../auth/presentation/models/user_model.dart';
import '../../auth/presentation/providers/user_provider.dart';

/// Shared favourite-star wiring for donor cards (BlDonorCard).
///
/// Every screen that renders a donor card used to repeat the same
/// null-guarded check and the same toggle-with-notice callback. [ownerId]
/// is the donor's owner uid (`String?` on both DonorModel and
/// BloodRequestModel), so one pair of helpers covers both model types.

/// `isFavourite` value for a donor card: favourite only when the donor has
/// an owner account AND that uid is in the current user's favourites.
bool donorIsFavourite(UserModel user, String? ownerId) =>
    ownerId != null && user.favourites.contains(ownerId);

/// `onFavouriteTap` value for a donor card: `null` (star disabled) when the
/// donor has no owner account, otherwise toggles the favourite and sends
/// the "added you to favourites" notification via
/// [UserService.toggleFavouriteWithNotice].
VoidCallback? donorFavouriteTap(BuildContext context, String? ownerId) {
  if (ownerId == null) return null;
  return () => UserService.toggleFavouriteWithNotice(
        context.read<UserProvider>(),
        ownerId,
      );
}
