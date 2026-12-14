// 应用内更新：Android 用原生下载 + 安装器，其它平台用浏览器下载兜底。
export 'update_installer_types.dart';
export 'update_installer_stub.dart' if (dart.library.io) 'update_installer_io.dart';
