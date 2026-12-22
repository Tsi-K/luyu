#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"
#include "window_limits.h"

namespace {

constexpr wchar_t kWindowTitle[] = L"\u65C5\u8BED Lvyu";
constexpr wchar_t kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
constexpr wchar_t kSingleInstanceMutex[] =
    L"Local\\Lvyu.Desktop.SingleInstance";

// 桌面上重复双击时不再启动第二个进程：把已经运行的窗口唤回前台即可。
void FocusExistingWindow() {
  HWND existing = nullptr;
  // 首个实例可能正在创建窗口，短暂等待它出现。
  for (int attempt = 0; attempt < 50 && existing == nullptr; ++attempt) {
    existing = ::FindWindowW(kWindowClassName, kWindowTitle);
    if (existing == nullptr) {
      ::Sleep(100);
    }
  }
  if (existing == nullptr) {
    return;
  }
  if (::IsIconic(existing)) {
    ::ShowWindow(existing, SW_RESTORE);
  } else {
    ::ShowWindow(existing, SW_SHOW);
  }
  ::BringWindowToTop(existing);
  ::SetForegroundWindow(existing);
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // 单实例限制限定在当前登录会话内：同一用户反复打开程序只会保留一个
  // 窗口；不同用户 / 远程桌面会话各自仍可打开一份。CreateMutex 失败时
  // 不阻止启动，避免系统资源异常导致应用完全无法打开。
  HANDLE single_instance_mutex =
      ::CreateMutexW(nullptr, TRUE, kSingleInstanceMutex);
  if (single_instance_mutex != nullptr &&
      ::GetLastError() == ERROR_ALREADY_EXISTS) {
    ::CloseHandle(single_instance_mutex);
    FocusExistingWindow();
    return EXIT_SUCCESS;
  }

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
  const int min_width = std::min(kMinWindowWidth, work_width);
  const int min_height = std::min(kMinWindowHeight, work_height);
  int width = work_width - 48;
  if (width > 1280) {
    width = 1280;
  }
  if (width < min_width) {
    width = min_width;
  }
  int height = work_height - 48;
  if (height > 820) {
    height = 820;
  }
  if (height < min_height) {
    height = min_height;
  }
  Win32Window::Point origin((work_width - width) / 2,
                            (work_height - height) / 2);
  Win32Window::Size size(width, height);
  if (!window.Create(kWindowTitle, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  if (single_instance_mutex != nullptr) {
    ::CloseHandle(single_instance_mutex);
  }
  ::CoUninitialize();
  return EXIT_SUCCESS;
}
