class AnswerValidator {
  const AnswerValidator();

  String? validate(Map<String, dynamic> item, Map<String, dynamic> value) {
    final type = item['type'];
    if (type == 'single_choice' || type == 'multiple_choice') {
      final options =
          (value['self'] is List ? value['self'] as List : [value['self']])
              .where((e) => e != null)
              .toList();
      final accepted = (value['accepted'] as List? ?? const []);
      if (options.isEmpty || accepted.isEmpty) {
        return 'Responda os dois campos.';
      }
      if (type == 'single_choice' && options.length != 1) {
        return 'Escolha uma única resposta.';
      }
      if (options.toSet().length != options.length ||
          accepted.toSet().length != accepted.length) {
        return 'Remova as opções repetidas.';
      }
      final known = (item['options'] as List? ?? const [])
          .map((e) => e['code'])
          .toSet();
      if ([...options, ...accepted].any((option) => !known.contains(option))) {
        return 'Há uma opção inválida.';
      }
      return null;
    }
    final self = num.tryParse(value['self']?.toString() ?? '');
    final accepted = value['accepted'];
    final min = num.tryParse(accepted?['min']?.toString() ?? '');
    final max = num.tryParse(accepted?['max']?.toString() ?? '');
    final itemMin = item['min'] as num?;
    final itemMax = item['max'] as num?;
    final step = item['step'] as num? ?? 1;
    if (self == null ||
        min == null ||
        max == null ||
        itemMin == null ||
        itemMax == null) {
      return 'Informe valores válidos.';
    }
    if (min > max ||
        self < itemMin ||
        self > itemMax ||
        min < itemMin ||
        max > itemMax) {
      return 'Confira os limites informados.';
    }
    if (((self - itemMin) / step) % 1 != 0 ||
        ((min - itemMin) / step) % 1 != 0 ||
        ((max - itemMin) / step) % 1 != 0) {
      return 'Use o intervalo permitido.';
    }
    return null;
  }
}
