import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/app_tokens.g.dart';

class OtpCodeInput extends StatelessWidget {
  const OtpCodeInput({
    required this.controller,
    required this.focusNode,
    required this.length,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final preferredGap = AppSpace.spaceXs;
      final width =
          ((constraints.maxWidth - preferredGap * (length - 1)) / length).clamp(
            0.0,
            60.0,
          );
      final gap = length > 1
          ? (constraints.maxWidth - width * length) / (length - 1)
          : 0.0;

      return Semantics(
        label: 'Código de acesso, $length dígitos',
        child: SizedBox(
          height: width,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: List.generate(length * 2 - 1, (childIndex) {
                  if (childIndex.isOdd) return SizedBox(width: gap);
                  final index = childIndex ~/ 2;
                  final value = controller.text;
                  final focused = focusNode.hasFocus && index == value.length;
                  return SizedBox.square(
                    dimension: width,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.colorSurfaceField,
                        borderRadius: BorderRadius.circular(
                          AppRadius.radiusControl,
                        ),
                        border: Border.all(
                          color: focused
                              ? AppColors.colorBorderStrong
                              : AppColors.colorBorderField,
                          width: focused ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          index < value.length ? value[index] : '',
                          style: AppType.styles['text-title-md']?.copyWith(
                            color: AppColors.colorContentDefault,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              TextField(
                controller: controller,
                focusNode: focusNode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                autofillHints: const [AutofillHints.oneTimeCode],
                autocorrect: false,
                enableSuggestions: false,
                showCursor: false,
                maxLength: length,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(length),
                ],
                onChanged: (_) => onChanged(),
                onSubmitted: (_) => onSubmitted(),
                style: const TextStyle(
                  color: Colors.transparent,
                  fontSize: 1,
                  height: 1,
                ),
                cursorColor: Colors.transparent,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  counterText: '',
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
