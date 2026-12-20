import 'package:window_manager/window_manager.dart';

extension FlowWindow on Window {
  void applyNativeTitleBar(bool enabled) {
    titleBarStyle = enabled ? TitleBarStyle.normal : TitleBarStyle.hidden;
    isWindowControlButtonsVisible = enabled;
  }
}

void withCurrentWindow(void Function(Window window) action) {
  final window = WindowManager.instance.getCurrent();
  if (window == null) return;
  try {
    action(window);
  } finally {
    window.dispose();
  }
}
