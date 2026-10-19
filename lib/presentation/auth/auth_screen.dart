import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/design/app_tokens.g.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/resimilar_repository.dart';
import '../shared/widgets.dart';
import 'widgets/otp_code_input.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.repository,
    required this.onAuthenticated,
    required this.onUpdateRequired,
    super.key,
  });
  final ResimilarRepository repository;
  final VoidCallback onAuthenticated;
  final VoidCallback onUpdateRequired;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class BrazilianPhoneFormatter extends TextInputFormatter {
  const BrazilianPhoneFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 11 ? digits.substring(0, 11) : digits;
    final output = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i == 0) output.write('(');
      if (i == 2) output.write(') ');
      if (i == (limited.length == 11 ? 7 : 6)) output.write('-');
      output.write(limited[i]);
    }
    final text = output.toString();
    final digitsBeforeCursor = newValue.text
        .substring(
          0,
          newValue.selection.baseOffset.clamp(0, newValue.text.length),
        )
        .replaceAll(RegExp(r'\D'), '')
        .length;
    var cursorOffset = text.startsWith('(') ? 1 : 0;
    var digitsSeen = 0;
    for (var i = 0; i < text.length; i++) {
      if (RegExp(r'\d').hasMatch(text[i])) {
        digitsSeen++;
        cursorOffset = i + 1;
        if (digitsSeen == digitsBeforeCursor) break;
      }
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}

class _AuthScreenState extends State<AuthScreen> {
  final _phone = TextEditingController();
  final _birthDate = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  bool _codeSent = false;
  bool _accountNotFound = false;
  bool _busy = false;
  String? _error;
  int _resendSeconds = 0;
  int _expiresSeconds = 0;
  int _codeLength = 6;
  int _attemptsLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _codeFocus.addListener(_onCodeFocusChanged);
  }

  void _onCodeFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _birthDate.dispose();
    _code.dispose();
    _codeFocus.removeListener(_onCodeFocusChanged);
    _codeFocus.dispose();
    super.dispose();
  }

  String get _phoneForApi => _phone.text.replaceAll(RegExp(r'\D'), '');

  String get _birthDateForApi {
    final parts = _birthDate.text.split('/');
    if (parts.length != 3) return '';
    return '${parts[2]}-${parts[1]}-${parts[0]}';
  }

  Future<void> _pickBirthDate() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      initialDate: DateTime(1994),
    );
    if (date != null) {
      _birthDate.text =
          '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().padLeft(4, '0')}';
    }
  }

  Future<void> _requestCode() async {
    if (_phoneForApi.length < 10 ||
        _phoneForApi.length > 11 ||
        _birthDateForApi.isEmpty) {
      setState(() => _error = 'Informe seu telefone e sua data de nascimento.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response = await widget.repository.requestCode(
        _phoneForApi,
        _birthDateForApi,
      );
      _acceptCodeResponse(response);
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
        return;
      }
      if (failure.status == 429) {
        _startCountdown(failure.retryAfter ?? 2, 0);
      }
      _accountNotFound = failure.code == 'account_not_found';
      _error = _accountNotFound ? null : _friendlyError(failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_code.text.length != _codeLength) {
      setState(() => _error = 'Digite os $_codeLength números do código.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.verifyCode(_phoneForApi, _code.text);
      FocusManager.instance.primaryFocus?.unfocus();
      widget.onAuthenticated();
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
        return;
      }
      final attempts = failure.details['attempts_left'] as int?;
      if (attempts != null) _attemptsLeft = attempts;
      if (failure.code == 'otp_expired') {
        _expiresSeconds = 0;
        _error = 'Esse código expirou. Peça outro para continuar.';
      } else if (failure.code == 'otp_locked') {
        _error = 'As tentativas acabaram. Peça um novo código.';
      } else if (failure.code == 'otp_invalid') {
        _error =
            'Código incorreto. ${_attemptsLeft > 0 ? 'Restam $_attemptsLeft tentativas.' : ''}';
      } else {
        _error = _friendlyError(failure);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _acceptCodeResponse(Map<String, dynamic> response) {
    _codeLength = (response['code_length'] as num?)?.toInt() ?? 6;
    _code.clear();
    _attemptsLeft = 0;
    _codeSent = true;
    _startCountdown(
      (response['resend_after'] as num?)?.toInt() ?? 0,
      (response['expires_in'] as num?)?.toInt() ?? 0,
    );
  }

  void _startCountdown(int resendAfter, int expiresIn) {
    _timer?.cancel();
    setState(() {
      _resendSeconds = resendAfter;
      _expiresSeconds = expiresIn;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendSeconds == 0 && _expiresSeconds == 0) {
        timer.cancel();
      } else {
        setState(() {
          if (_resendSeconds > 0) _resendSeconds--;
          if (_expiresSeconds > 0) _expiresSeconds--;
        });
      }
    });
  }

  String _formatDuration(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  String _friendlyError(ApiFailure failure) => switch (failure.code) {
    'account_not_found' =>
      'Não encontramos uma conta com esse telefone. Confira o número informado.',
    'phone_invalid' => 'Confira o telefone e tente novamente.',
    'resend_too_soon' => 'Ainda não é possível pedir outro código.',
    'timeout' || 'network' =>
      'Não foi possível alcançar o servidor. Verifique sua conexão e tente novamente.',
    _ =>
      failure.status >= 500
          ? 'O servidor está indisponível no momento. Tente novamente.'
          : 'Não foi possível continuar. Confira os dados e tente novamente.',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: _accountNotFound
              ? StateContent(
                  title: 'Não encontramos sua conta',
                  description:
                      'Confira o telefone informado e tente novamente.',
                  action: 'Corrigir telefone',
                  onAction: () => setState(() => _accountNotFound = false),
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpace.spaceLg),
                  children: [
                    const SizedBox(height: AppSpace.space2Xl),
                    Text(
                      _codeSent ? 'Digite o código' : 'Como falamos com você',
                      style: AppType.styles['text-title-lg'],
                    ),
                    const SizedBox(height: AppSpace.spaceSm),
                    Text(
                      _codeSent
                          ? 'Para este desafio, use o código 246810. Ele não é enviado por SMS; o servidor valida o código e o prazo.'
                          : 'Pedimos seu telefone para saber se você já tem conta no Resimilar e para devolver o acesso se um dia você perder o caminho de entrada.',
                      style: AppType.styles['text-body']?.copyWith(
                        color: AppColors.colorContentMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpace.space2Xl),
                    if (!_codeSent) ...[
                      Text(
                        'Telefone',
                        style: AppType.styles['text-body-strong'],
                      ),
                      const SizedBox(height: AppSpace.spaceXs),
                      Row(
                        children: [
                          Container(
                            width: 74,
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.spaceSm,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.colorSurfaceField,
                              border: Border.all(
                                color: AppColors.colorBorderField,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.radiusControl,
                              ),
                            ),
                            child: const Center(child: Text('+55')),
                          ),
                          const SizedBox(width: AppSpace.spaceXs),
                          Expanded(
                            child: TextField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                const BrazilianPhoneFormatter(),
                              ],
                              decoration: const InputDecoration(
                                hintText: '(51) 9 0000-0000',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.spaceLg),
                      Text(
                        'Data de nascimento',
                        style: AppType.styles['text-body-strong'],
                      ),
                      const SizedBox(height: AppSpace.spaceXs),
                      TextField(
                        controller: _birthDate,
                        readOnly: true,
                        onTap: _pickBirthDate,
                        decoration: const InputDecoration(
                          hintText: 'dd/mm/aaaa',
                        ),
                      ),
                      const SizedBox(height: AppSpace.spaceLg),
                      Text(
                        'O Resimilar é restrito a maiores de 18 anos.',
                        style: AppType.styles['text-body-sm']?.copyWith(
                          color: AppColors.colorContentMuted,
                        ),
                      ),
                    ] else ...[
                      OtpCodeInput(
                        controller: _code,
                        focusNode: _codeFocus,
                        length: _codeLength,
                        onChanged: () => setState(() {}),
                        onSubmitted: _verify,
                      ),
                      Text(
                        _expiresSeconds == 0
                            ? 'O código expirou. Peça outro para continuar.'
                            : 'O código expira em ${_formatDuration(_expiresSeconds)}.',
                        style: AppType.styles['text-body-sm']?.copyWith(
                          color: AppColors.colorContentMuted,
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: AppSpace.spaceMd),
                      InlineNotice(message: _error!, error: true),
                    ],
                    const SizedBox(height: AppSpace.spaceLg),
                    FilledButton(
                      onPressed:
                          _busy ||
                              (!_codeSent && _resendSeconds > 0) ||
                              (_codeSent && _code.text.length != _codeLength)
                          ? null
                          : (_codeSent ? _verify : _requestCode),
                      child: _busy
                          ? const SizedBox(
                              width: AppSize.sizeIconMd,
                              height: AppSize.sizeIconMd,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_codeSent ? 'Confirmar' : 'Enviar o código'),
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: AppSpace.spaceMd),
                      TextButton.icon(
                        onPressed: _resendSeconds == 0 && !_busy
                            ? _requestCode
                            : null,
                        icon: const PhosphorIcon(
                          PhosphorIconsRegular.clock,
                          size: AppSize.sizeIconMd,
                        ),
                        label: Text(
                          _resendSeconds == 0
                              ? 'Pedir outro código'
                              : 'Pedir outro código em ${_formatDuration(_resendSeconds)}',
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _codeSent = false;
                            _error = null;
                          });
                        },
                        child: const Text('Trocar o número'),
                      ),
                      const SizedBox(height: AppSpace.spaceLg),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpace.spaceMd),
                        decoration: BoxDecoration(
                          color: AppColors.colorSurfaceDefault,
                          borderRadius: BorderRadius.circular(
                            AppRadius.radiusSheet,
                          ),
                        ),
                        child: Text(
                          'O código deste desafio é 246810. O servidor controla o prazo e o limite de tentativas; depois disso, peça um novo código.',
                          style: AppType.styles['text-body-sm']?.copyWith(
                            color: AppColors.colorContentMuted,
                          ),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: AppSpace.spaceLg),
                      Text(
                        'Após informar seus dados, use o código 246810 deste desafio. Não há envio por SMS; o servidor valida o código e o prazo.',
                        textAlign: TextAlign.center,
                        style: AppType.styles['text-body-sm']?.copyWith(
                          color: AppColors.colorContentMuted,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    ),
  );
}
