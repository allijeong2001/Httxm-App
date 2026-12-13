import 'package:flutter/foundation.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/providers/app_state.dart';

/// 面具状态：管理当前激活的 mask、面具列表、增删改。
/// 切换 mask = 切换 AI 角色，聊天页会据此重新加载该 mask 的独立记录。
class MaskProvider with ChangeNotifier {
  final AppState app;
  MaskProvider(this.app);

  List<Mask> _masks = [];
  Mask? _current;
  bool _loading = true;

  List<Mask> get masks => _masks;
  Mask? get current => _current;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _masks = await app.maskRepo.getAll();
    if (_masks.isEmpty) {
      _current = await app.maskRepo.ensureDefault();
      _masks = [_current!];
    } else {
      _current = _masks.firstWhere(
        (m) => m.id == _current?.id,
        orElse: () => _masks.first,
      );
    }
    _loading = false;
    notifyListeners();
  }

  /// 切换角色。调用方需随后重新加载聊天记录。
  Future<void> switchTo(String maskId) async {
    final target = await app.maskRepo.getById(maskId);
    if (target == null) return;
    _current = target;
    notifyListeners();
  }

  Future<void> save(Mask mask) async {
    await app.maskRepo.upsert(mask);
    await load();
  }

  Future<void> delete(String maskId) async {
    await app.maskRepo.delete(maskId);
    if (_current?.id == maskId) _current = null;
    await load();
  }

  Future<Mask> createDefault() => app.maskRepo.ensureDefault();
}
