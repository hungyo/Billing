import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../widgets/store_profile_form.dart';

/// Shown once, on first launch, until the store profile is saved.
class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              color: theme.colorScheme.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.diamond_outlined,
                      size: 36, color: theme.colorScheme.onPrimaryContainer),
                  const SizedBox(height: 8),
                  Text('Welcome',
                      style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Set up your jewellery store. These details appear on your '
                    'invoices and can be changed later in Settings.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StoreProfileForm(
                submitLabel: 'Save & start billing',
                onSubmit: (r) => context.read<AppState>().saveProfile(
                      r.profile,
                      newLogo: r.newLogo,
                      removeLogo: r.removeLogo,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
