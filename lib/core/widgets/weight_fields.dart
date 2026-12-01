import 'package:flutter/material.dart';

import '../design/context_ext.dart';
import '../utils/formatters.dart';
import '../utils/weight_calc.dart';
import 'app_card.dart';
import 'fields.dart';

/// Packages, optional Gross weight, nett per package and total kg.
/// Editing gross weight autofills nett with the same value and recalculates
/// total; editing nett or packages recalculates total (with the 2-of-3 rule
/// preserved when total is edited directly).
class WeightFields extends StatefulWidget {
  const WeightFields({
    super.key,
    required this.pkgs,
    required this.nett,
    required this.total,
    this.gross,
    this.errors = const {},
    this.keys = const (pkgs: 'pkgs', nett: 'nett', total: 'ttl_kgs'),
    this.grossKey = 'gross_weight',
    this.nettLabel = 'Per pkg',
    this.hideHints = false,
  });

  final TextEditingController pkgs;
  final TextEditingController nett;
  final TextEditingController total;
  final TextEditingController? gross;
  final Map<String, String> errors;
  final ({String pkgs, String nett, String total}) keys;
  final String grossKey;
  final String nettLabel;
  final bool hideHints;

  @override
  State<WeightFields> createState() => _WeightFieldsState();
}

class _WeightFieldsState extends State<WeightFields> {
  final _calc = WeightCalc();

  @override
  void initState() {
    super.initState();
    _calc.seed([
      if (widget.pkgs.text.isNotEmpty) WeightField.pkgs,
      if (widget.nett.text.isNotEmpty) WeightField.nett,
      if (widget.total.text.isNotEmpty) WeightField.total,
    ]);
  }

  void _edited(WeightField f) {
    final r = _calc.onEdit(
      f,
      pkgs: Fmt.parse(widget.pkgs.text),
      nett: Fmt.parse(widget.nett.text),
      total: Fmt.parse(widget.total.text),
    );
    void put(TextEditingController c, double? v, WeightField which) {
      if (_calc.derived != which) return;
      final text = v == null ? '' : Fmt.editable(v);
      if (c.text != text) c.text = text;
    }

    put(widget.pkgs, r.pkgs, WeightField.pkgs);
    put(widget.nett, r.nett, WeightField.nett);
    put(widget.total, r.total, WeightField.total);
    setState(() {});
  }

  void _grossEdited(String value) {
    if (widget.nett.text != value) widget.nett.text = value;
    // Ensure total recalculates from packages × nett when packages is set.
    if (widget.pkgs.text.trim().isNotEmpty) {
      _calc.seed(const [WeightField.pkgs]);
    }
    _edited(WeightField.nett);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = _calc.derived;
    final hint = widget.hideHints ? '' : null;
    Widget cell(String label, TextEditingController ctl, WeightField f, String key, {bool ints = false, String? suffix}) {
      final derived = d == f;
      return Container(
        color: derived ? c.accentTint : null,
        child: FieldInput(
          label: label,
          hint: hint,
          caption: derived ? 'Calculated' : null,
          captionAccent: derived,
          controller: ctl,
          error: widget.errors[key],
          suffix: suffix,
          keyboardType: TextInputType.numberWithOptions(decimal: !ints),
          inputFormatters: ints ? digitsOnly : decimalOnly,
          onChanged: (_) => _edited(f),
        ),
      );
    }

    return GroupedSection(
      label: 'Weight',
      footer: Text(
        widget.gross != null
            ? 'Gross weight autofills ${widget.nettLabel.toLowerCase()}. Total updates from packages × ${widget.nettLabel.toLowerCase()}.'
            : 'Enter any two. The third is calculated.',
      ),
      children: [
        cell('Packages', widget.pkgs, WeightField.pkgs, widget.keys.pkgs, ints: true),
        if (widget.gross != null)
          FieldInput(
            label: 'Gross weight',
            hint: hint,
            controller: widget.gross!,
            error: widget.errors[widget.grossKey],
            suffix: 'kg',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: decimalOnly,
            onChanged: _grossEdited,
          ),
        cell(widget.nettLabel, widget.nett, WeightField.nett, widget.keys.nett, suffix: 'kg'),
        cell('Total', widget.total, WeightField.total, widget.keys.total, suffix: 'kg'),
      ],
    );
  }
}
