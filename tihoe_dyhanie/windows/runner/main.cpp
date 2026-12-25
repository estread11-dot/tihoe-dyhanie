#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter_windows.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

namespace {

// Russian app name, written as escapes so the source stays plain ASCII.
constexpr const wchar_t kWindowTitle[] =
    L"\u0422\u0438\u0445\u043e\u0435 "
    L"\u0434\u044b\u0445\u0430\u043d\u0438\u0435";

// The installer uses the same name (AppMutex) to detect a running app.
constexpr const wchar_t kInstanceMutexName[] = L"TihoeDyhanie.SingleInstance";

// Preferred window size in logical pixels.
constexpr int kWindowWidth = 1100;
constexpr int kWindowHeight = 800;

// Brings the already running window to the front.
void ActivateRunningInstance() {
  HWND existing =
      ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW", kWindowTitle);
  if (existing == nullptr) {
    return;
  }
  if (::IsIconic(existing)) {
    ::ShowWindow(existing, SW_RESTORE);
  }
  ::SetForegroundWindow(existing);
}

// Centers the window on the primary monitor and keeps it inside the work area,
// so it also fits small laptop screens with display scaling.
void ComputeWindowBounds(Win32Window::Point* origin, Win32Window::Size* size) {
  RECT work{};
  if (!::SystemParametersInfoW(SPI_GETWORKAREA, 0, &work, 0)) {
    return;
  }
  const POINT corner = {0, 0};
  const UINT dpi = FlutterDesktopGetDpiForMonitor(
      ::MonitorFromPoint(corner, MONITOR_DEFAULTTOPRIMARY));
  const double scale = dpi / 96.0;
  const int work_width = static_cast<int>((work.right - work.left) / scale);
  const int work_height = static_cast<int>((work.bottom - work.top) / scale);
  const int width = (std::min)(kWindowWidth, work_width);
  const int height = (std::min)(kWindowHeight, work_height);
  size->width = width;
  size->height = height;
  origin->x = static_cast<int>(work.left / scale) + (work_width - width) / 2;
  origin->y = static_cast<int>(work.top / scale) + (work_height - height) / 2;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Only one window: a second copy would overwrite the practice history.
  ::CreateMutexW(nullptr, FALSE, kInstanceMutexName);
  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    ActivateRunningInstance();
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
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(kWindowWidth, kWindowHeight);
  ComputeWindowBounds(&origin, &size);
  if (!window.Create(kWindowTitle, origin, size)) {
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
