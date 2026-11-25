import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/donor_info_row_model.dart';
import '../l10n/app_strings.dart';

class CreateDonorBloodScreen extends StatelessWidget {
  const CreateDonorBloodScreen({super.key});

  static const Color _dividerColor = Color(0xFFF4F4F7);
  static const Color _consentBg = Color(0xFFF8F8FA);
  static const Color _iconCircleBg = Color(0xFFFCE8E8);
  static const Color _subText = Color(0xFF6E6B6B);
  static const Color _socialBorder = Color(0xFF1E88E5);

  static List<DonorInfoRowModel> _profileRows(BuildContext context) => [
        DonorInfoRowModel(icon: Icons.person_outline, label: t(context, 'Name'), value: 'Jane Cooper'),
        DonorInfoRowModel(icon: Icons.favorite_border, label: t(context, 'Blood Group'), value: 'O+'),
        DonorInfoRowModel(icon: Icons.manage_accounts_outlined, label: t(context, 'Age'), value: '30'),
        DonorInfoRowModel(icon: Icons.female, label: t(context, 'Gender'), value: 'Male'),
        DonorInfoRowModel(icon: Icons.near_me_outlined, label: t(context, 'City'), value: t(context, 'Dhaka')),
        DonorInfoRowModel(icon: Icons.language, label: t(context, 'Country'), value: t(context, 'Bangladesh')),
        DonorInfoRowModel(icon: Icons.phone_outlined, label: t(context, 'Mobile'), value: '+8801677786190'),
        DonorInfoRowModel(icon: Icons.chat_bubble_outline, label: t(context, 'Email'), value: 'mial.youremail.com'),
      ];

  static const List<String> _socialAssets = [
    'assets/images/Icons/social_facebook.png',
    'assets/images/Icons/social_twitter.png',
    'assets/images/Icons/social_telegram.png',
    'assets/images/Icons/social_linkedin.png',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildConsentCard(context),
                    const SizedBox(height: 18),
                    _buildProfileInfoCard(context),
                    const SizedBox(height: 22),
                    Text(
                      t(context, 'About You'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'libero tempore, cum soluta nobis est eligendi optio cumque nihil impedit quo minus id quod maxime placeat facere possimus',
                      style: TextStyle(
                        fontSize: 13,
                        color: _subText,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      t(context, 'Social Media'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (int i = 0; i < _socialAssets.length; i++) ...[
                          _SocialSquareButton(assetPath: _socialAssets[i]),
                          if (i < _socialAssets.length - 1)
                            const SizedBox(width: 12),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 8,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                size: 20,
                color: AppColors.text,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          Center(
            child: Text(
              t(context, 'Create Donot Blood'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _consentBg,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(context, 'Are you sure willing donet blood with below information.'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: AppColors.text,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  t(context, '(The below information is based on your profile)'),
                  style: TextStyle(
                    fontSize: 11,
                    color: _subText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 38,
            height: 22,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.centerLeft,
            child: Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfoCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.fieldBorder, width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          for (int i = 0; i < _profileRows(context).length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: _iconCircleBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _profileRows(context)[i].icon,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _profileRows(context)[i].label,
                    style: const TextStyle(
                      fontSize: 14,
                      color: _subText,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _profileRows(context)[i].value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.text,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (i < _profileRows(context).length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                color: _dividerColor,
              ),
          ],
        ],
      ),
    );
  }
}

class _SocialSquareButton extends StatelessWidget {
  final String assetPath;

  const _SocialSquareButton({required this.assetPath});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {},
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: CreateDonorBloodScreen._socialBorder,
              width: 1,
            ),
          ),
          child: Center(
            child: Image.asset(
              assetPath,
              width: 24,
              height: 24,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
