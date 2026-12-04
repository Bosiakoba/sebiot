import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/constants.dart';
import '../../../core/decimal_parse.dart';
import '../../../domain/entities/tariff.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/status_banner.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../application/settings_controller.dart';

String _errorText(TariffFieldError e) => switch (e) {
  TariffFieldError.name => SettingsStrings.nameError,
  TariffFieldError.rate => SettingsStrings.rateError,
  TariffFieldError.limit => SettingsStrings.limitError,
  TariffFieldError.increase => SettingsStrings.increaseError,
};

class _Row {
  _Row({String limit = '', String rate = ''})
    : limit = TextEditingController(text: limit),
      rate = TextEditingController(text: rate);
  final TextEditingController limit;
  final TextEditingController rate;
  void dispose() {
    limit.dispose();
    rate.dispose();
  }
}

class TariffEditorPage extends ConsumerStatefulWidget {
  const TariffEditorPage({super.key});

  @override
  ConsumerState<TariffEditorPage> createState() => _TariffEditorPageState();
}

class _TariffEditorPageState extends ConsumerState<TariffEditorPage> {
  final _name = TextEditingController(text: kDefaultTariffName);
  final _single = TextEditingController();
  final List<_Row> _rows = [_Row(), _Row()];
  bool _blocks = false;
  Map<String, TariffFieldError> _errors = const {};
  bool _seeded = false;

  @override
  void dispose() {
    _name.dispose();
    _single.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _seed(Tariff? t) {
    if (_seeded || t == null) return;
    _seeded = true;
    _name.text = t.name;
    String rate(int v) => formatScaledDecimal(v, decimals: kRateDecimals);
    if (t.isSingleRate) {
      _single.text = rate(t.blocks.single.rateMicroCedisPerKwh);
    } else {
      _blocks = true;
      for (final r in _rows) {
        r.dispose();
      }
      _rows
        ..clear()
        ..addAll([
          for (final b in t.blocks)
            _Row(
              limit: b.upTo == null
                  ? ''
                  : formatScaledDecimal(b.upTo!.value, decimals: kKwhDecimals),
              rate: rate(b.rateMicroCedisPerKwh),
            ),
        ]);
    }
  }

  Future<void> _save() async {
    final rows = _blocks
        ? [
            for (final r in _rows)
              TariffRowText(limit: r.limit.text, rate: r.rate.text),
          ]
        : [TariffRowText(limit: '', rate: _single.text)];
    final result = validateTariffForm(name: _name.text, rows: rows);
    setState(() => _errors = result.errors);
    if (result.blocks == null) return;
    final r = await ref
        .read(settingsProvider.notifier)
        .saveTariff(_name.text, result.blocks!);
    if (!mounted || r == null) return;
    if (r.failureOrNull == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    _seed(ref.watch(settingsProvider).value?.tariff);
    final sync =
        ref.watch(commandSyncProvider)[SyncKeys.tariff] ?? const SyncIdle();
    final pending = sync is SyncPending;
    final live = ref.watch(linkLiveProvider);
    String? err(String key) =>
        _errors[key] == null ? null : _errorText(_errors[key]!);
    return Scaffold(
      appBar: AppBar(title: const Text(SettingsStrings.tariffEditorTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.md),
        children: [
          FadeSlideIn(
            order: 0,
            child: InstrumentCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _name,
                    enabled: !pending,
                    maxLength: kTariffNameMaxLength,
                    decoration: InputDecoration(
                      labelText: SettingsStrings.tariffName,
                      prefixIcon: const Icon(Icons.label_outline_rounded),
                      errorText: err('name'),
                    ),
                  ),
                  const SizedBox(height: Space.sm),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text(SettingsStrings.single),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text(SettingsStrings.blocksMode),
                      ),
                    ],
                    selected: {_blocks},
                    onSelectionChanged: pending
                        ? null
                        : (s) => setState(() {
                            _blocks = s.first;
                            _errors = const {};
                          }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          if (!_blocks)
            FadeSlideIn(
              order: 1,
              child: InstrumentCard(
                child: _RateField(
                  controller: _single,
                  enabled: !pending,
                  error: err('rate:0'),
                ),
              ),
            )
          else
            for (var i = 0; i < _rows.length; i++) ...[
              FadeSlideIn(
                order: i + 1,
                child: _BlockRow(
                  index: i,
                  row: _rows[i],
                  isLast: i == _rows.length - 1,
                  previousLimit: i == 0 ? null : _rows[i - 1].limit.text,
                  enabled: !pending,
                  limitError: err('limit:$i'),
                  rateError: err('rate:$i'),
                  onRemove: i == 0 || _rows.length <= 2
                      ? null
                      : () => setState(() => _rows.removeAt(i).dispose()),
                ),
              ),
              const SizedBox(height: Space.md),
            ],
          if (_blocks && _rows.length < kMaxTariffBlocks)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: pending
                    ? null
                    : () => setState(
                        () => _rows.insert(_rows.length - 1, _Row()),
                      ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(SettingsStrings.addBlock),
              ),
            ),
          const SizedBox(height: Space.lg),
          if (sync case SyncFailed(:final failure)) ...[
            StatusBanner(
              kind: BannerKind.fault,
              message: FailureMessages.of(failure),
            ),
            const SizedBox(height: Space.md),
          ],
          if (!live) ...[
            const StatusBanner(
              kind: BannerKind.warning,
              message: FailureMessages.boardOffline,
            ),
            const SizedBox(height: Space.md),
          ],
          if (pending)
            const Center(
              child: StatusChip(
                kind: StatusKind.pending,
                label: CommonStrings.pending,
              ),
            )
          else
            FilledButton(
              onPressed: live ? _save : null,
              child: const Text(SettingsStrings.saveTariff),
            ),
        ],
      ),
    );
  }
}

class _RateField extends StatelessWidget {
  const _RateField({
    required this.controller,
    required this.enabled,
    required this.error,
  });
  final TextEditingController controller;
  final bool enabled;
  final String? error;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    style: context.readings.readingSmall,
    decoration: InputDecoration(
      labelText: SettingsStrings.rate,
      prefixText: '${CommonStrings.currency} ',
      errorText: error,
    ),
  );
}

class _BlockRow extends StatelessWidget {
  const _BlockRow({
    required this.index,
    required this.row,
    required this.isLast,
    required this.previousLimit,
    required this.enabled,
    required this.limitError,
    required this.rateError,
    required this.onRemove,
  });

  final int index;
  final _Row row;
  final bool isLast;
  final String? previousLimit;
  final bool enabled;
  final String? limitError;
  final String? rateError;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => InstrumentCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                SettingsStrings.blockLabel(index + 1),
                style: context.text.titleSmall,
              ),
            ),
            if (onRemove != null)
              IconButton(
                tooltip: SettingsStrings.removeBlock,
                onPressed: enabled ? onRemove : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
          ],
        ),
        const SizedBox(height: Space.sm),
        if (isLast)
          Text(
            previousLimit == null || previousLimit!.isEmpty
                ? SettingsStrings.above
                : SettingsStrings.aboveLimit(previousLimit!),
            style: context.readings.label,
          )
        else
          TextField(
            controller: row.limit,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: SettingsStrings.upTo,
              errorText: limitError,
            ),
          ),
        const SizedBox(height: Space.sm),
        _RateField(controller: row.rate, enabled: enabled, error: rateError),
      ],
    ),
  );
}
