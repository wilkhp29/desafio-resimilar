import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/app_tokens.g.dart';

class UpdateScreen extends StatelessWidget {
  const UpdateScreen({super.key});
  static const storeUrl = String.fromEnvironment(
    'STORE_URL',
    defaultValue:
        'https://play.google.com/store/apps/details?id=com.resimilar.app',
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.system_update_alt,
                  size: AppSpace.space2Xl,
                  color: AppColors.colorBrandDefault,
                ),
                const SizedBox(height: AppSpace.spaceMd),
                Text(
                  'Atualização necessária',
                  style: AppType.styles['text-title-lg'],
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpace.spaceSm),
                const Text(
                  'Para continuar usando o Resimilar, instale a versão mais recente.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpace.spaceLg),
                FilledButton(
                  onPressed: () => launchUrl(
                    Uri.parse(storeUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const Text('Abrir loja'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
