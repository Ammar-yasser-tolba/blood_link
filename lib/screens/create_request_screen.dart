import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/request_form_field.dart';

class CreateRequestScreen extends StatelessWidget {
  const CreateRequestScreen({super.key});

  static const Color _dividerColor = Color(0xFFF4F4F7);
  static const Color _iconColor = Color(0xFF6E6B6B);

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
                    const RequestFormField(
                      label: 'Post Title',
                      hint: 'Type title',
                    ),
                    const SizedBox(height: 18),
                    RequestFormField(
                      label: 'Select Group',
                      hint: 'Blood group',
                      readOnly: true,
                      onTap: () {},
                      suffixIcon: const Icon(
                        Icons.arrow_drop_down,
                        color: _iconColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const RequestFormField(
                      label: 'Amount of Request Blood',
                      hint: 'Type how much',
                    ),
                    const SizedBox(height: 18),
                    RequestFormField(
                      label: 'Date',
                      hint: 'Select Date',
                      readOnly: true,
                      onTap: () {},
                      suffixIcon: const Icon(
                        Icons.calendar_today,
                        color: _iconColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const RequestFormField(
                      label: 'Hospital Name',
                      hint: 'Select Date',
                    ),
                    const SizedBox(height: 18),
                    const RequestFormField(
                      label: 'Why do you need blood?',
                      hint: 'Type why',
                      maxLines: 5,
                    ),
                    const SizedBox(height: 18),
                    const RequestFormField(
                      label: 'Contact person Name',
                      hint: 'Type name',
                    ),
                    const SizedBox(height: 18),
                    const RequestFormField(
                      label: 'Mobile number',
                      hint: 'Type mobile number',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 18),
                    RequestFormField(
                      label: 'Country',
                      hint: 'Select country',
                      readOnly: true,
                      onTap: () {},
                      suffixIcon: const Icon(
                        Icons.arrow_drop_down,
                        color: _iconColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 18),
                    RequestFormField(
                      label: 'City',
                      hint: 'Select city',
                      readOnly: true,
                      onTap: () {},
                      suffixIcon: const Icon(
                        Icons.arrow_drop_down,
                        color: _iconColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: 'Get Started',
                      onPressed: () => Navigator.of(context).maybePop(),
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
          const Center(
            child: Text(
              'Create Request',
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
}
