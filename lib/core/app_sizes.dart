/// Shared measurements. Device-independent values taken from the designs.
class AppSizes {
  AppSizes._();

  /// Left/right page gutter used by every form screen.
  static const double pagePadding = 20;

  // Profile setup screen -----------------------------------------------------

  static const double profileAvatarSize = 66;
  static const double profileFieldRadius = 8;
  static const double profileFieldHeight = 40;
  static const double profileDropdownHeight = 44;
  static const double profileButtonHeight = 46;

  static const double profileHeaderTopPadding = 24;
  static const double profileHeaderBottomPadding = 24;
  static const double profileAvatarTopGap = 24;
  static const double profileAvatarTitleGap = 12;
  static const double profileTitleFormGap = 24;

  /// Gap between a label and its input.
  static const double profileLabelGap = 10;

  /// Gap after a text field / after a dropdown respectively.
  static const double profileTextFieldGap = 22;
  static const double profileDropdownGap = 18;

  static const double profileNextButtonGap = 32;
  static const double profileBottomPadding = 20;

  // Basic information screen (profile setup step 2) --------------------------

  /// Gap under the date field before the computed age line.
  static const double profileAgeGap = 8;

  /// Height of the multi-line "About yourself" box.
  static const double profileAboutFieldHeight = 144;

  // Upload your image screen (profile setup step 3) --------------------------

  static const double profileUploadBoxHeight = 120;
  static const double profileUploadBoxRadius = 12;
  static const double profileUploadIconSize = 28;
  static const double profileUploadIconLabelGap = 14;
  static const double profileUploadHintGap = 14;
  static const double profileUploadDashLength = 7;
  static const double profileUploadDashGap = 7;
  static const double profileUploadButtonHeight = 44;

  // Profile details screen ---------------------------------------------------

  /// Bar content height above the 1 px divider (total bar = 72).
  static const double profileDetailsTopBarHeight = 71;
  static const double profileDetailsAvatarSize = 72;
  static const double profileDetailsAvatarTopGap = 24;
  static const double profileDetailsAvatarNameGap = 16;
  static const double profileDetailsNameBloodGap = 8;
  static const double profileDetailsBloodButtonsGap = 12;
  static const double profileDetailsActionWidth = 113;
  static const double profileDetailsActionHeight = 44;
  static const double profileDetailsActionGap = 17;
  static const double profileDetailsActionRadius = 6;
  static const double profileDetailsHeaderBottomGap = 24;
  static const double profileDetailsCardRadius = 12;
  static const double profileDetailsTabHeight = 54;
  static const double profileDetailsTabListGap = 32;
  static const double profileDetailsRowHeight = 49;
  static const double profileDetailsRowLeftPadding = 18;
  static const double profileDetailsRowRightPadding = 20;
  static const double profileDetailsRowDividerLeft = 20;
  static const double profileDetailsRowDividerRight = 21;
  static const double profileDetailsIconSize = 24;
  static const double profileDetailsIconGlyphSize = 14;
  static const double profileDetailsIconLabelGap = 11;
  static const double profileDetailsCardBottomPadding = 4;
  static const double profileDetailsSectionGap = 24;
  static const double profileDetailsParagraphGap = 8;
  static const double profileDetailsSocialIconsGap = 16;
  static const double profileDetailsSocialSize = 48;
  static const double profileDetailsSocialRadius = 8;
  static const double profileDetailsSocialItemGap = 12;
  static const double profileDetailsBottomPadding = 20;

  // Profile details — Create Ads tab ----------------------------------------

  /// Gap between the tab rule and the ad card.
  static const double profileDetailsAdCardGap = 18;
  static const double profileDetailsAdCardPadding = 16;
  static const double profileDetailsAdCardVerticalPadding = 20;
  static const double profileDetailsAdBadgeSize = 44;
  static const double profileDetailsAdBadgeTextGap = 16;
  static const double profileDetailsAdTitleMetaGap = 8;
  static const double profileDetailsAdMetaGap = 4;
  static const double profileDetailsAdMetaIconSize = 16;
  static const double profileDetailsAdMetaIconGap = 6;

  // Blood Donar screen -------------------------------------------------------

  /// Vertical padding around the 48 px place-selector tap target. The text
  /// itself still sits about 20 px below the top bar.
  static const double bloodDonorPlaceTopPadding = 12;
  static const double bloodDonorPlaceBottomPadding = 8;
  static const double bloodDonorPlaceMinHeight = 48;

  static const double bloodDonorCardGap = 16;
  static const double bloodDonorCardRadius = 8;
  static const double bloodDonorCardMinHeight = 70;
  static const double bloodDonorCardHorizontalPadding = 16;
  static const double bloodDonorCardVerticalPadding = 12;
  static const double bloodDonorAvatarSize = 46;
  static const double bloodDonorAvatarTextGap = 14;
  static const double bloodDonorNamePhoneGap = 6;
  static const double bloodDonorPhoneIconSize = 16;
  static const double bloodDonorPhoneIconGap = 6;

  static const double bloodDonorDropWidth = 24;
  static const double bloodDonorDropHeight = 28;
  static const double bloodDonorDropStrokeWidth = 1.5;
  static const double bloodDonorDropTextSize = 9;

  static const double bloodDonorFilterHeight = 36;
  static const double bloodDonorFilterRadius = 18;
  static const double bloodDonorFilterHorizontalPadding = 14;
  static const double bloodDonorFilterTextGap = 6;
  static const double bloodDonorFilterTapPadding = 6;
  static const double bloodDonorFilterBottom = 26;
  static const double bloodDonorListBottomPadding = 88;

  // Notification screen ------------------------------------------------------

  static const double notificationBadgeSize = 56;
  static const double notificationBadgeIconSize = 30;
  static const double notificationTextGap = 16;

  static const double notificationSectionTopGap = 22;
  static const double notificationSectionBottomGap = 19;

  static const double notificationTitleSubtitleGap = 4;
  static const double notificationSubtitleTimeGap = 10;
  static const double notificationLinkTopGap = 8;
  static const double notificationLinkTimeGap = 16;

  static const double notificationRowGap = 17;
  static const double notificationRowDividerGap = 16;
  static const double notificationDividerHeight = 1;
  static const double notificationBottomPadding = 20;

  // Inbox screen --------------------------------------------------------------

  static const double inboxSearchHeight = 40;
  static const double inboxSearchRadius = 10;
  static const double inboxSearchTopGap = 12;
  static const double inboxSearchBottomGap = 16;
  static const double inboxSearchIconSize = 18;
  static const double inboxSearchHorizontalPadding = 14;
  static const double inboxSearchIconGap = 10;

  static const double inboxAvatarSize = 50;
  static const double inboxTextGap = 18;
  static const double inboxRowVerticalPadding = 12;
  static const double inboxRowGap = 13;
  static const double inboxTitleTimestampGap = 8;
  static const double inboxNameMessageGap = 4;
  static const double inboxBadgeSize = 16;
  static const double inboxBadgeGap = 6;
  static const double inboxBottomPadding = 20;

  // Create Request screen ------------------------------------------------------

  /// Top bar content height above the 1 px divider.
  static const double createRequestTopBarHeight = 60;

  /// Gap from the divider (or a field) to the next label.
  static const double createRequestTopPadding = 24;
  static const double createRequestFieldGap = 24;

  /// Gap between a label and its field.
  static const double createRequestLabelGap = 8;

  static const double createRequestTextFieldHeight = 40;
  static const double createRequestDropdownHeight = 44;
  static const double createRequestChevronSize = 16;

  /// Extra vertical tap padding that keeps a 40/44 px field at a 48 px target.
  static const double createRequestTapPadding = 4;
  static const double createRequestDropdownTapPadding = 2;

  static const double createRequestTextAreaHeight = 140;
  static const double createRequestButtonHeight = 44;
  static const double createRequestButtonGap = 32;
  static const double createRequestBottomPadding = 20;

  // Search screen --------------------------------------------------------------

  /// Bar content height above its 1 px divider (total bar = 73).
  static const double searchTopBarHeight = 72;
  static const double searchFieldTopGap = 20;
  static const double searchFieldHeight = 47;
  static const double searchFieldRadius = 8;

  /// Gap from a block's bottom to the next section title, and from a section
  /// title to its content.
  static const double searchSectionGap = 38;
  static const double searchSectionContentGap = 14;

  /// The tag pills carry their own transparent tap padding, so their row needs
  /// a smaller lead-in than the card/chip sections.
  static const double searchTagsTopGap = 6;
  static const double searchRequestTopGap = 28;
  static const double searchDonorTopGap = 32;

  static const double searchChipWidth = 72;
  static const double searchChipHeight = 55;
  static const double searchChipRadius = 8;
  static const double searchChipGap = 16;
  static const double searchChipDropWidth = 26;
  static const double searchChipDropHeight = 36;
  static const double searchChipDropTextSize = 9;

  static const double searchTagHeight = 33;
  static const double searchTagRadius = 16;
  static const double searchTagGap = 16;
  static const double searchTagHorizontalPadding = 14;

  static const double searchCardHeight = 103;
  static const double searchCardRadius = 8;
  static const double searchCardGap = 16;
  static const double searchCardHorizontalPadding = 16;
  static const double searchCardVerticalPadding = 14;
  static const double searchCardAvatarSize = 40;
  static const double searchCardAvatarTextGap = 14;
  static const double searchCardTextGap = 10;
  static const double searchCardMetaGap = 4;
  static const double searchCardMetaIconSize = 14;
  static const double searchCardMetaIconTextGap = 8;

  static const double searchDonorCardHeight = 77;

  static const double searchBottomNavHeight = 69;
  static const double searchBottomNavIconSize = 22;
  static const double searchBottomNavIconLabelGap = 6;
  static const double searchBottomPadding = 20;
}
