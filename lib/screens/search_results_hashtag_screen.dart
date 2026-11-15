import 'package:flutter/material.dart';
import '../models/blood_request_model.dart';
import '../widgets/blood_request_card.dart';

class SearchResultsHashtagScreen extends StatelessWidget {
  const SearchResultsHashtagScreen({super.key});

  static const Color _black = Color(0xFF111111);
  static const Color _divider = Color(0xFFF4F4F7);

  static const List<BloodRequestModel> _requests = [
    BloodRequestModel(
      title: 'Emergency B+ Blood Need for oldman',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
    ),
    BloodRequestModel(
      title: 'Blood Needed for oldman (B+)',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            const Divider(height: 1, thickness: 1, color: _divider),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                itemCount: _requests.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return BloodRequestCard(request: _requests[index]);
                },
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
                color: _black,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const Center(
            child: Text(
              '#Oldman',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _black,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
