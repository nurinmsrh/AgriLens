import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class AgriLensAppBar extends StatefulWidget implements PreferredSizeWidget {
  const AgriLensAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  State<AgriLensAppBar> createState() => _AgriLensAppBarState();
}

class _AgriLensAppBarState extends State<AgriLensAppBar> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  // Starts as "no internet", because the app is made to work without it.
  bool _online = false;

  @override
  void initState() {
    super.initState();
    Connectivity().checkConnectivity().then(_update).catchError((_) {});
    _subscription = Connectivity().onConnectivityChanged.listen(_update);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _update(List<ConnectivityResult> results) {
    final online = results.any(
          (r) =>
      r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet,
    );
    if (mounted && online != _online) {
      setState(() => _online = online);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          Image.asset(
            'assets/images/agrilens_logo.png',
            height: 32,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.eco, color: scheme.primary),
          ),
          const SizedBox(width: 8),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Agri',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text: 'Lens',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _online ? Icons.wifi : Icons.wifi_off,
                  size: 16,
                  color: scheme.onPrimaryContainer,
                ),
                const SizedBox(width: 6),
                Text(
                  _online ? 'Ada Internet' : 'Tiada Internet',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}