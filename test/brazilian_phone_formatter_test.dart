import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/presentation/auth/auth_screen.dart';

void main() {
  const formatter = BrazilianPhoneFormatter();

  TextEditingValue edit(String text, int cursor) => formatter.formatEditUpdate(
    const TextEditingValue(),
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    ),
  );

  test('formats mobile and landline phones with Brazilian punctuation', () {
    expect(edit('51990000001', 11).text, '(51) 99000-0001');
    expect(edit('5130000000', 10).text, '(51) 3000-0000');
  });

  test('keeps cursor after the same digit when editing in the middle', () {
    final formatted = edit('51990000001', 5);
    expect(formatted.text, '(51) 99000-0001');
    expect(formatted.selection.baseOffset, 8);
  });

  test('limits input to eleven digits', () {
    expect(edit('519900000012345', 15).text, '(51) 99000-0001');
  });
}
