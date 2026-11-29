import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../auth/presentation/companion/companion_linked_tv.dart';
import '../../../auth/presentation/companion/companion_login_pairing_copy.dart';
import '../../../auth/presentation/companion/companion_login_pairing_page.dart';
import '../../../auth/presentation/companion/companion_login_pairing_panels.dart';
import '../../domain/entities/linked_tv.dart';
import '../../domain/usecases/list_linked_tvs.dart';
import '../../domain/usecases/rename_linked_tv.dart';
import '../../domain/usecases/select_active_tv.dart';

/// Wires DSN-050 linked-TV UI to devices use cases (CMP-022).
///
/// Login remains a design-shell credential gate; after sign-in, TVs load from
/// [ListLinkedTvs], active choice persists locally, rename hits PATCH.
class CompanionLinkedTvsBinder extends StatefulWidget {
  const CompanionLinkedTvsBinder({
    super.key,
    this.listLinkedTvs,
    this.renameLinkedTv,
    this.selectActiveTv,
    this.initialEmail = CompanionLoginPairingCopy.demoAccountEmail,
  });

  final ListLinkedTvs? listLinkedTvs;
  final RenameLinkedTv? renameLinkedTv;
  final SelectActiveTv? selectActiveTv;
  final String initialEmail;

  @override
  State<CompanionLinkedTvsBinder> createState() =>
      _CompanionLinkedTvsBinderState();
}

class _CompanionLinkedTvsBinderState extends State<CompanionLinkedTvsBinder> {
  var _step = CompanionLoginPairingStep.login;
  late String _email = widget.initialEmail;
  var _loading = false;
  String? _error;
  List<CompanionLinkedTv> _tvs = const <CompanionLinkedTv>[];

  ListLinkedTvs get _list {
    return widget.listLinkedTvs ??
        (AppDependencies.isMounted
            ? AppDependencies.instance.listLinkedTvs
            : null) ??
        (throw StateError('ListLinkedTvs required'));
  }

  RenameLinkedTv get _rename {
    return widget.renameLinkedTv ??
        (AppDependencies.isMounted
            ? AppDependencies.instance.renameLinkedTv
            : null) ??
        (throw StateError('RenameLinkedTv required'));
  }

  SelectActiveTv get _select {
    return widget.selectActiveTv ??
        (AppDependencies.isMounted
            ? AppDependencies.instance.selectActiveTv
            : null) ??
        (throw StateError('SelectActiveTv required'));
  }

  Future<void> _loadTvs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _list();
      if (!mounted) return;
      setState(() {
        _tvs = items.map(CompanionLinkedTv.fromDomain).toList(growable: false);
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = CompanionLoginPairingCopy.loadErrorMessage;
      });
    }
  }

  Future<void> _onSignedIn(String email) async {
    setState(() {
      _email = email;
      _step = CompanionLoginPairingStep.linkedTvs;
    });
    await _loadTvs();
  }

  Future<void> _onSelect(CompanionLinkedTv tv) async {
    await _select(tv.toDomain());
    if (!mounted) return;
    setState(() {
      _tvs = [
        for (final item in _tvs)
          CompanionLinkedTv(
            id: item.id,
            name: item.name,
            connection: item.connection,
            isActive: item.id == tv.id,
          ),
      ];
    });
  }

  Future<void> _onRename(CompanionLinkedTv tv) async {
    final next = await showCompanionRenameTvDialog(
      context,
      currentName: tv.name,
    );
    if (next == null || !mounted) return;
    if (next.isEmpty) {
      setState(() => _error = CompanionLoginPairingCopy.emptyNameMessage);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated = await _rename(id: tv.id, name: next);
      if (!mounted) return;
      setState(() {
        _tvs = [
          for (final item in _tvs)
            if (item.id == updated.id)
              CompanionLinkedTv.fromDomain(updated)
            else
              item,
        ];
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = CompanionLoginPairingCopy.renameErrorMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_step == CompanionLoginPairingStep.login) {
      return CompanionLoginPairingPage(
        accountEmail: _email,
        onSignedIn: _onSignedIn,
      );
    }

    return CompanionLoginPairingPage(
      initialStep: CompanionLoginPairingStep.linkedTvs,
      accountEmail: _email,
      linkedTvs: _tvs,
      loadingTvs: _loading,
      tvsError: _error,
      onSelectTv: _onSelect,
      onRenameTv: _onRename,
      onRetryTvs: _loadTvs,
    );
  }
}

/// Convenience for tests that already have domain [LinkedTv] lists.
List<CompanionLinkedTv> companionLinkedTvsFromDomain(List<LinkedTv> tvs) {
  return tvs.map(CompanionLinkedTv.fromDomain).toList(growable: false);
}
