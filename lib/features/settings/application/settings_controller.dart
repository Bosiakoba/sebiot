import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/decimal_parse.dart';
import '../../../core/result.dart';
import '../../../domain/entities/board.dart';
import '../../../domain/entities/command.dart';
import '../../../domain/entities/tariff.dart';
import '../../../domain/value_objects/watt_hours.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../history/application/history_controller.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/application/command_sync_controller.dart';
import '../../shared/application/session_controller.dart';
import '../../shared/providers.dart';

/// Settings screen data.
final class SettingsView {
  const SettingsView({required this.email, required this.tariff});
  final String? email;
  final Tariff? tariff;
}

class SettingsController extends AsyncNotifier<SettingsView> {
  @override
  Future<SettingsView> build() async {
    final email = await ref.read(authRepositoryProvider).currentAccountEmail();
    final settings = await ref.read(getSettingsProvider).call();
    if (settings case Err(:final failure)) throw failure;
    return SettingsView(
      email: email.valueOrNull,
      tariff: settings.valueOrNull!.tariff,
    );
  }

  /// Sends a new policy. The radio keeps showing the confirmed policy.
  Future<void> setPolicy(RestorationPolicy p) async {
    final session = ref.read(boardSessionProvider.notifier);
    await ref
        .read(commandSyncProvider.notifier)
        .run(
          SyncKeys.policy,
          (id) => ref.read(saveRestorationPolicyProvider).call(p, id: id),
          onConfirmed: (_) => session.confirmPolicy(p),
          onTimeout: session.refresh,
        );
  }

  /// Sends a tariff. Costs everywhere are recomputed once it is confirmed.
  Future<Result<Acknowledged>?> saveTariff(
    String name,
    List<TariffBlock> blocks,
  ) => ref
      .read(commandSyncProvider.notifier)
      .run(
        SyncKeys.tariff,
        (id) => ref
            .read(saveTariffProvider)
            .call(name: name, blocks: blocks, id: id),
        onConfirmed: (_) {
          ref
            ..invalidateSelf()
            ..invalidate(todayProvider)
            ..invalidate(historyDataProvider);
        },
      );

  Future<void> signOut() => ref.read(sessionProvider.notifier).signOut();

  Future<void> unpair() async {
    final r = await ref.read(boardRepositoryProvider).unpair();
    if (r is Ok) ref.read(sessionProvider.notifier).unpaired();
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsController, SettingsView>(
      SettingsController.new,
    );

// ------------------------------------------------------------ tariff form

/// A problem with one tariff form field.
enum TariffFieldError { name, rate, limit, increase }

/// One block row as typed. The last row has no limit.
final class TariffRowText {
  const TariffRowText({required this.limit, required this.rate});
  final String limit;
  final String rate;
}

/// Errors keyed by field ("name", "rate:0", "limit:1"), or the blocks.
final class TariffFormResult {
  const TariffFormResult(this.errors, this.blocks);
  final Map<String, TariffFieldError> errors;
  final List<TariffBlock>? blocks;
}

/// Parses and validates the editor without using double.
TariffFormResult validateTariffForm({
  required String name,
  required List<TariffRowText> rows,
}) {
  final errors = <String, TariffFieldError>{};
  final n = name.trim().length;
  if (n < kTariffNameMinLength || n > kTariffNameMaxLength) {
    errors['name'] = TariffFieldError.name;
  }
  final blocks = <TariffBlock>[];
  int? previous;
  for (var i = 0; i < rows.length; i++) {
    final isLast = i == rows.length - 1;
    final rate = parseDecimalToScaled(
      rows[i].rate.trim(),
      decimals: kRateDecimals,
    );
    if (rate == null) errors['rate:$i'] = TariffFieldError.rate;
    WattHours? upTo;
    if (!isLast) {
      final wh = parseDecimalToScaled(
        rows[i].limit.trim(),
        decimals: kKwhDecimals,
      );
      if (wh == null || wh <= 0) {
        errors['limit:$i'] = TariffFieldError.limit;
      } else if (previous != null && wh <= previous) {
        errors['limit:$i'] = TariffFieldError.increase;
      } else {
        previous = wh;
        upTo = WattHours(wh);
      }
    }
    blocks.add(TariffBlock(upTo: upTo, rateMicroCedisPerKwh: rate ?? 0));
  }
  return TariffFormResult(errors, errors.isEmpty ? blocks : null);
}
