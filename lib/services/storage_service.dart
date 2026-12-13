import 'dart:io';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:xiaoshouji/core/id_utils.dart';

/// 本地存储服务：所有图片（头像 / 背景 / 表情 / 礼物）只存本机 App 沙盒，
/// 绝不上传云端。数据库只保存返回的本地路径。
class StorageService {
  final ImagePicker _picker = ImagePicker();

  /// 从相册选一张图并复制到 App 私有目录，返回可长期保存的路径。
  /// [kind] 用于子目录分类：avatar / background / sticker / chat / gift。
  Future<String?> pickAndSave(String kind) async {
    final xFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (xFile == null) return null;
    return saveFile(File(xFile.path), kind);
  }

  /// 把已有文件复制到分类目录。
  Future<String> saveFile(File source, String kind) async {
    final dir = await _appDir(kind);
    final ext = p.extension(source.path).isEmpty
        ? '.jpg'
        : p.extension(source.path);
    final dest = p.join(dir.path, '${IdUtils.newId()}$ext');
    await source.copy(dest);
    return dest;
  }

  /// 从网络链接下载表情包到本地（用于「通过链接添加表情」）。
  Future<String> downloadSticker(String url) async {
    // 延迟导入避免顶层依赖 http；Dio 已在依赖中，这里直接用。
    final dio = DioWrapper.client;
    final response = await dio.get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    final dir = await _appDir('sticker');
    final dest = p.join(dir.path, '${IdUtils.newId()}.img');
    final file = File(dest);
    await file.writeAsBytes(response.data ?? <int>[]);
    return dest;
  }

  Future<Directory> _appDir(String kind) async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'xiaoshouji', kind));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// 删除本地图片（删除面具时清理，避免垃圾堆积）。
  Future<void> remove(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// 计算缓存目录大小（设置页展示用）。
  Future<int> cacheSizeBytes() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'xiaoshouji'));
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }
}

/// 极简 Dio 单例，供下载表情使用（与 ApiService 隔离，避免拦截器干扰）。
class DioWrapper {
  DioWrapper._();
  static final client = Dio();
}
