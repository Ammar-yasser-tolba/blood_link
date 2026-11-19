import 'package:blood_link/core/app_text_styles.dart';
import 'package:blood_link/screens/blog_screen.dart';
import 'package:blood_link/screens/chat_screen.dart';
import 'package:blood_link/screens/faq_screen.dart';
import 'package:blood_link/screens/settings_screen.dart';
import 'package:blood_link/screens/tag_detail_screen.dart';
import 'package:blood_link/screens/tags_screen.dart';
import 'package:flutter/material.dart';

/// Ordered preview wrapper for the six screens built in this session.
///
/// The individual screen implementations stay in their own files; this file
/// only merges them into one navigable sequence:
/// Chat → Tags → Tag → FAQ → Blog → Settings.
class AllScreensFlow extends StatefulWidget {
  const AllScreensFlow({super.key});

  @override
  State<AllScreensFlow> createState() => _AllScreensFlowState();
}

class _AllScreensFlowState extends State<AllScreensFlow> {
  static const List<_FlowScreen> _screens = [
    _FlowScreen(name: 'Chat', screen: ChatScreen()),
    _FlowScreen(name: 'Tags', screen: TagsScreen()),
    _FlowScreen(name: 'Tag', screen: TagDetailScreen()),
    _FlowScreen(name: 'FAQ', screen: FaqScreen()),
    _FlowScreen(name: 'Blog', screen: BlogScreen()),
    _FlowScreen(name: 'Settings', screen: SettingsScreen()),
  ];

  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= _screens.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.ease,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _controller,
        onPageChanged: (index) => setState(() => _index = index),
        children: [for (final entry in _screens) entry.screen],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: AppFlowDimens.controlPadding),
          color: Colors.white,
          child: Row(
            children: [
              _FlowControl(
                icon: Icons.arrow_back,
                label: 'Previous screen',
                enabled: _index > 0,
                onTap: () => _goTo(_index - 1),
              ),
              Expanded(
                child: Text(
                  '${_index + 1}/${_screens.length} · ${_screens[_index].name}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.listTitle,
                ),
              ),
              _FlowControl(
                icon: Icons.arrow_forward,
                label: 'Next screen',
                enabled: _index < _screens.length - 1,
                onTap: () => _goTo(_index + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlowScreen {
  final String name;
  final Widget screen;

  const _FlowScreen({required this.name, required this.screen});
}

class _FlowControl extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _FlowControl({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: AppFlowDimens.controlSize,
          height: AppFlowDimens.controlSize,
          child: Center(child: Icon(icon)),
        ),
      ),
    );
  }
}

/// Local sizing tokens for this preview-only wrapper.
class AppFlowDimens {
  AppFlowDimens._();

  static const double controlSize = 48;
  static const double controlPadding = 12;
}
