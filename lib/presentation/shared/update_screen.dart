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
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 144,
                    height: 56,
                    child: CustomPaint(
                      painter: _DashedPlaceholderPainter(),
                      child: Center(
                        child: Text(
                          'Logotipo\n(vetor oficial pendente)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.colorContentMuted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.spaceMd),
                  Text(
                    'Atualize o Resimilar',
                    style: AppType.styles['text-title-lg'],
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpace.spaceSm),
                  const Text(
                    'Esta versão do aplicativo não conversa mais com o servidor. Para continuar, instale a versão nova.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpace.spaceLg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => launchUrl(
                        Uri.parse(storeUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: const Text('Abrir a loja'),
                    ),
                  ),
                  const SizedBox(height: AppSpace.spaceSm),
                  Text(
                    'Não há outro caminho: um aplicativo incompatível não tem como operar em segurança.',
                    textAlign: TextAlign.center,
                    style: AppType.styles['text-caption']?.copyWith(
                      color: AppColors.colorContentMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DashedPlaceholderPainter extends CustomPainter {
  const _DashedPlaceholderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.colorBorderField
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppBorder.borderHairline;
    const dash = 4.0;
    const gap = 4.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      final end = (x + dash).clamp(0.0, size.width).toDouble();
      canvas.drawLine(Offset(x, 0), Offset(end, 0), paint);
      canvas.drawLine(Offset(x, size.height), Offset(end, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += dash + gap) {
      final end = (y + dash).clamp(0.0, size.height).toDouble();
      canvas.drawLine(Offset(0, y), Offset(0, end), paint);
      canvas.drawLine(Offset(size.width, y), Offset(size.width, end), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
