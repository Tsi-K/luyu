#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  // 桌面版默认用适合宽屏的尺寸，但不超出当前屏幕的工作区；
  // Win32Window 会再乘以 DPI，所以这里用 96dpi 的逻辑像素计算。
  RECT work_area;
  ::SystemParametersInfoW(SPI_GETWORKAREA, 0, &work_area, 0);
  HDC screen = ::GetDC(nullptr);
  const int dpi = screen ? ::GetDeviceCaps(screen, LOGPIXELSX) : 96;
  if (screen) {
    ::ReleaseDC(nullptr, screen);
  }
  const int work_width =
      ::MulDiv(work_area.right - work_area.left, 96, dpi);
  const int work_height =
      ::MulDiv(work_area.bottom - work_area.top, 96, dpi);
  int width = work_width - 48;
  if (width > 1280) {
    width = 1280;
  }
  if (width < 480) {
    width = work_width;
  }
  int height = work_height - 48;
  if (height > 820) {
    height = 820;
  }
  if (height < 560) {
    height = work_height;
  }
  Win32Window::Point origin((work_width - width) / 2,
                            (work_height - height) / 2);
  Win32Window::Size size(width, height);
  if (!window.Create(L"\u65C5\u8BED Luyu", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
