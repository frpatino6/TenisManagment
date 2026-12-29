// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'match_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(matchRepository)
const matchRepositoryProvider = MatchRepositoryProvider._();

final class MatchRepositoryProvider
    extends
        $FunctionalProvider<MatchRepository, MatchRepository, MatchRepository>
    with $Provider<MatchRepository> {
  const MatchRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'matchRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$matchRepositoryHash();

  @$internal
  @override
  $ProviderElement<MatchRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MatchRepository create(Ref ref) {
    return matchRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MatchRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MatchRepository>(value),
    );
  }
}

String _$matchRepositoryHash() => r'51ce914b34de3958fded9c480ab1d0a30bcbcce0';

@ProviderFor(opponents)
const opponentsProvider = OpponentsProvider._();

final class OpponentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ClubPlayer>>,
          List<ClubPlayer>,
          FutureOr<List<ClubPlayer>>
        >
    with $FutureModifier<List<ClubPlayer>>, $FutureProvider<List<ClubPlayer>> {
  const OpponentsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'opponentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$opponentsHash();

  @$internal
  @override
  $FutureProviderElement<List<ClubPlayer>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ClubPlayer>> create(Ref ref) {
    return opponents(ref);
  }
}

String _$opponentsHash() => r'78d43baecc14a39984be92bae4da99c3f6cdb1d9';

@ProviderFor(pendingMatches)
const pendingMatchesProvider = PendingMatchesProvider._();

final class PendingMatchesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PendingMatch>>,
          List<PendingMatch>,
          FutureOr<List<PendingMatch>>
        >
    with
        $FutureModifier<List<PendingMatch>>,
        $FutureProvider<List<PendingMatch>> {
  const PendingMatchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingMatchesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingMatchesHash();

  @$internal
  @override
  $FutureProviderElement<List<PendingMatch>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PendingMatch>> create(Ref ref) {
    return pendingMatches(ref);
  }
}

String _$pendingMatchesHash() => r'7af0a0c54090be13b795678a73dd8155bcdd00e8';

@ProviderFor(clubPendingMatches)
const clubPendingMatchesProvider = ClubPendingMatchesProvider._();

final class ClubPendingMatchesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ClubPendingMatch>>,
          List<ClubPendingMatch>,
          FutureOr<List<ClubPendingMatch>>
        >
    with
        $FutureModifier<List<ClubPendingMatch>>,
        $FutureProvider<List<ClubPendingMatch>> {
  const ClubPendingMatchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clubPendingMatchesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clubPendingMatchesHash();

  @$internal
  @override
  $FutureProviderElement<List<ClubPendingMatch>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ClubPendingMatch>> create(Ref ref) {
    return clubPendingMatches(ref);
  }
}

String _$clubPendingMatchesHash() =>
    r'9ebd8344aefd01ad10c8654d9d5de14a8d31a3ec';

@ProviderFor(RecordMatchAction)
const recordMatchActionProvider = RecordMatchActionProvider._();

final class RecordMatchActionProvider
    extends $NotifierProvider<RecordMatchAction, AsyncValue<void>> {
  const RecordMatchActionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordMatchActionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordMatchActionHash();

  @$internal
  @override
  RecordMatchAction create() => RecordMatchAction();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }
}

String _$recordMatchActionHash() => r'46e99d5c26b087cbd7ee08c4eee3f85e41e9b016';

abstract class _$RecordMatchAction extends $Notifier<AsyncValue<void>> {
  AsyncValue<void> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build();
    final ref = this.ref as $Ref<AsyncValue<void>, AsyncValue<void>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, AsyncValue<void>>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}
