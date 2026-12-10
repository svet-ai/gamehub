import 'package:elanplair_up/logic/question_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses RFC 4180 CSV with quotes, commas and multiple answers', () {
    const csv = 'subject_id,topic_id,lang,difficulty,kind,text,option_1,option_2,option_3,option_4,correct,explanation\n'
        'mathematics,,en,easy,,"What is 2+2, exactly?",3,4,5,"say ""six""",2,Two plus two equals four.\n'
        'physics,,ru,medium,multiple,Какие величины векторные?,Скорость,Масса,Сила,Время,"1;3",Скорость и сила имеют направление.\n';
    final items = QuestionIO.parse('bank.csv', csv);
    expect(items.length, 2);
    expect(items[0]['text'], 'What is 2+2, exactly?');
    expect(items[0]['options'][3], 'say "six"');
    expect(items[0]['correct'], [1]);
    expect(items[0]['kind'], 'single');
    expect(items[1]['correct'], [0, 2]);
    expect(items[1]['points'], 2);
    expect(QuestionIO.validate(items[0]), isEmpty);
    expect(QuestionIO.validate(items[1]), isEmpty);
  });

  test('CSV export round-trips', () {
    final items = [
      QuestionIO.normalizeItem({
        'subject_id': 'chemistry',
        'lang': 'kk',
        'difficulty': 'advanced',
        'text': 'Судың формуласы, қалай жазылады?',
        'options': ['H2O', 'CO2', 'O2', 'H2O2'],
        'correct': [0],
        'explanation': 'Су молекуласы екі сутек пен бір оттектен тұрады.',
      }),
    ];
    final back = QuestionIO.parse('x.csv', QuestionIO.toCsv(items));
    expect(back.single['text'], items.single['text']);
    expect(back.single['options'], items.single['options']);
    expect(back.single['correct'], [0]);
  });

  test('validation catches broken questions', () {
    final bad = QuestionIO.normalizeItem({
      'subject_id': 'mathematics',
      'lang': 'de',
      'difficulty': 'hard',
      'kind': 'single',
      'text': 'Hi',
      'options': ['a', 'a'],
      'correct': [5],
      'explanation': '',
    });
    final errors = QuestionIO.validate(bad, subjects: {'physics'});
    expect(errors, contains('options must be unique'));
    expect(errors, contains('correct answer out of range'));
    expect(errors.length, greaterThanOrEqualTo(6));
  });

  test('duplicate key ignores option order, case and spacing', () {
    final a = {'subject_id': 'm', 'lang': 'en', 'text': 'What is  X?', 'options': ['A', 'B']};
    final b = {'subject_id': 'm', 'lang': 'en', 'text': 'what is x?', 'options': ['b', 'a']};
    expect(QuestionIO.duplicateKey(a), QuestionIO.duplicateKey(b));
  });

  test('JSON must be an array', () {
    expect(() => QuestionIO.parse('x.json', '{}'), throwsFormatException);
  });
}
