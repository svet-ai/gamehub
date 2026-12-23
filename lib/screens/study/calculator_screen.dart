import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../logic/calculator.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Minimalist calculator: + − × ÷, %, brackets, decimals, √, AC, delete and a saved history.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expr = '';
  String? _result; // shown after "="
  String? _error;
  bool _justEvaluated = false;

  static const _operators = '+−×÷';

  String? get _preview {
    if (_expr.isEmpty || _justEvaluated) return null;
    try {
      final v = Calculator.evaluate(Calculator.autoClose(_expr));
      return Calculator.format(v);
    } on CalcException {
      return null;
    }
  }

  void _input(String key) {
    setState(() {
      _error = null;
      if (_justEvaluated) {
        // After "=", an operator continues from the result; anything else starts again.
        _expr = _operators.contains(key) || key == '%' ? (_result ?? '') : '';
        _justEvaluated = false;
        _result = null;
      }
      final last = _expr.isEmpty ? '' : _expr[_expr.length - 1];
      if (_operators.contains(key)) {
        if (_expr.isEmpty && key != '−') return;
        if (_operators.contains(last)) {
          _expr = _expr.substring(0, _expr.length - 1); // replace the previous operator
          if (_expr.isEmpty && key != '−') return;
        }
        if (last == '(' && key != '−') return;
      }
      if (key == '.') {
        final number = RegExp(r'[0-9.]*$').stringMatch(_expr) ?? '';
        if (number.contains('.')) return;
        if (number.isEmpty) key = '0.';
      }
      if (key == ')') {
        final open = '('.allMatches(_expr).length - ')'.allMatches(_expr).length;
        if (open <= 0 || _operators.contains(last) || last == '(' || last.isEmpty) return;
      }
      if (key == '%' && (last.isEmpty || _operators.contains(last) || last == '(' || last == '%' || last == '√')) {
        return;
      }
      if (_expr.length >= 120) return;
      _expr += key;
    });
  }

  void _delete() => setState(() {
    _error = null;
    if (_justEvaluated) {
      _justEvaluated = false;
      _result = null;
      return;
    }
    if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
  });

  void _clear() => setState(() {
    _expr = '';
    _result = null;
    _error = null;
    _justEvaluated = false;
  });

  Future<void> _equals() async {
    if (_expr.isEmpty || _justEvaluated) return;
    final t = context.tr;
    final expression = Calculator.autoClose(_expr);
    try {
      final text = Calculator.format(Calculator.evaluate(expression));
      setState(() {
        _expr = expression;
        _result = text;
        _justEvaluated = true;
      });
      await AppScope.read(context).study?.addCalc(expression, text);
    } on CalcException catch (e) {
      setState(
        () => _error = switch (e.error) {
          CalcError.divisionByZero => t('calc_err_div_zero'),
          CalcError.negativeRoot => t('calc_err_negative_root'),
          CalcError.tooLarge => t('calc_err_too_large'),
          CalcError.invalid => t('calc_err_invalid'),
        },
      );
    }
  }

  void _showHistory() {
    final t = context.tr;
    final state = AppScope.read(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.navy2,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final items = state.study?.calcHistory ?? const <Map<String, dynamic>>[];
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(child: Text(t('calc_history'), style: Theme.of(context).textTheme.titleLarge)),
                      if (items.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            await state.study?.clearCalcHistory();
                            setLocal(() {});
                          },
                          child: Text(t('clear')),
                        ),
                    ],
                  ),
                ),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(t('calc_history_empty'), style: const TextStyle(color: AppColors.textDim)),
                  )
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final h in items)
                          ListTile(
                            title: Text(
                              h['expression'] as String,
                              textAlign: TextAlign.right,
                              style: const TextStyle(color: AppColors.textDim),
                            ),
                            subtitle: Text(
                              '= ${h['result']}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text),
                            ),
                            onTap: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _expr = h['result'] as String;
                                _result = null;
                                _error = null;
                                _justEvaluated = false;
                              });
                            },
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _key(String label, {VoidCallback? onTap, Color? color, Color? text, Key? key, IconData? icon}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Material(
          color: color ?? Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            key: key ?? ValueKey('calc_$label'),
            borderRadius: BorderRadius.circular(20),
            onTap: onTap ?? () => _input(label),
            child: Center(
              child: icon != null
                  ? Icon(icon, color: text ?? AppColors.text)
                  : Text(
                      label,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: text ?? AppColors.text),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final op = AppColors.purple.withValues(alpha: 0.25);
    final fn = Colors.white.withValues(alpha: 0.12);
    final preview = _preview;
    return AppPage(
      title: t('calculator'),
      actions: [IconButton(tooltip: t('calc_history'), onPressed: _showHistory, icon: const Icon(Icons.history))],
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                alignment: Alignment.bottomRight,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _expr.isEmpty ? '0' : _expr,
                        key: const ValueKey('calc_expression'),
                        style: TextStyle(
                          fontSize: _justEvaluated ? 22 : 34,
                          color: _justEvaluated ? AppColors.textDim : AppColors.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_error != null)
                      Text(
                        _error!,
                        key: const ValueKey('calc_error'),
                        style: const TextStyle(color: AppColors.danger, fontSize: 16),
                      )
                    else
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _justEvaluated ? '= ${_result ?? ''}' : (preview == null ? '' : '= $preview'),
                          key: const ValueKey('calc_result'),
                          style: TextStyle(
                            fontSize: _justEvaluated ? 44 : 22,
                            fontWeight: _justEvaluated ? FontWeight.w800 : FontWeight.w400,
                            color: _justEvaluated ? AppColors.text : AppColors.textDim,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: Column(
                  children: [
                    for (final row in [
                      [
                        _key('AC', onTap: _clear, color: fn, text: AppColors.danger),
                        _key('(', color: fn),
                        _key(')', color: fn),
                        _key('÷', color: op),
                      ],
                      [_key('7'), _key('8'), _key('9'), _key('×', color: op)],
                      [_key('4'), _key('5'), _key('6'), _key('−', color: op)],
                      [_key('1'), _key('2'), _key('3'), _key('+', color: op)],
                      [_key('√', color: fn), _key('0'), _key('.'), _key('%', color: fn)],
                      [
                        _key(
                          '⌫',
                          onTap: _delete,
                          color: fn,
                          icon: Icons.backspace_outlined,
                          key: const ValueKey('calc_delete'),
                        ),
                        Expanded(
                          flex: 3,
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Material(
                              borderRadius: BorderRadius.circular(20),
                              clipBehavior: Clip.antiAlias,
                              child: Ink(
                                decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
                                child: InkWell(
                                  key: const ValueKey('calc_='),
                                  onTap: _equals,
                                  child: const Center(
                                    child: Text(
                                      '=',
                                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ])
                      Expanded(
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: row),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
