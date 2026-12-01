import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../features/requests/data/services/blood_data_provider.dart';

/// Shared pull-to-refresh behaviour for lists backed by
/// [BloodDataProvider].
///
/// Runs [bump] (the caller's `setState(() => _refreshKey++)`, which resets
/// the paged list), retries the provider fetch and keeps the refresh
/// indicator visible for ~300ms so the spinner does not flash.
Future<void> onListRefresh(
  BloodDataProvider data,
  VoidCallback bump,
) async {
  bump();
  data.retry();
  await Future<void>.delayed(const Duration(milliseconds: 300));
}
