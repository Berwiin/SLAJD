// Cela obrazovka a zakaz zhasinani displeje pri prehravani.
#pragma once
#include <windows.h>
#include <dwmapi.h>

#include <flutter/binary_messenger.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <variant>

inline void SlajdFullscreen(HWND hwnd, bool on) {
  static bool full = false;
  static LONG_PTR style = 0;
  static WINDOWPLACEMENT place = {sizeof(WINDOWPLACEMENT)};
  if (on == full) return;
  if (on) {
    MONITORINFO mi = {sizeof(MONITORINFO)};
    GetWindowPlacement(hwnd, &place);
    if (!GetMonitorInfo(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST), &mi)) return;
    style = GetWindowLongPtr(hwnd, GWL_STYLE);
    SetWindowLongPtr(hwnd, GWL_STYLE, style & ~static_cast<LONG_PTR>(WS_OVERLAPPEDWINDOW));
    SetWindowPos(hwnd, HWND_TOP, mi.rcMonitor.left, mi.rcMonitor.top,
                 mi.rcMonitor.right - mi.rcMonitor.left, mi.rcMonitor.bottom - mi.rcMonitor.top,
                 SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
  } else {
    SetWindowLongPtr(hwnd, GWL_STYLE, style);
    SetWindowPlacement(hwnd, &place);
    SetWindowPos(hwnd, nullptr, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
  }
  full = on;
}

inline WNDPROC& SlajdOldProc() {
  static WNDPROC proc = nullptr;
  return proc;
}

// Nejmensi velikost okna, aby se rozlozeni na sirku vzdy veslo.
inline LRESULT CALLBACK SlajdWndProc(HWND hwnd, UINT msg, WPARAM w, LPARAM l) {
  if (msg == WM_GETMINMAXINFO) {
    const int dpi = static_cast<int>(GetDpiForWindow(hwnd));
    auto* info = reinterpret_cast<MINMAXINFO*>(l);
    info->ptMinTrackSize.x = MulDiv(1000, dpi, 96);
    info->ptMinTrackSize.y = MulDiv(640, dpi, 96);
    return 0;
  }
  return CallWindowProc(SlajdOldProc(), hwnd, msg, w, l);
}

// Okno na sirku uprostred obrazovky, tmava lista v barve aplikace.
inline void SetupSlajdWindow(HWND hwnd) {
  SlajdOldProc() = reinterpret_cast<WNDPROC>(
      SetWindowLongPtr(hwnd, GWLP_WNDPROC, reinterpret_cast<LONG_PTR>(SlajdWndProc)));
  const BOOL dark = TRUE;
  DwmSetWindowAttribute(hwnd, 20 /* DWMWA_USE_IMMERSIVE_DARK_MODE */, &dark, sizeof(dark));
  const COLORREF caption = RGB(7, 8, 10);
  DwmSetWindowAttribute(hwnd, 35 /* DWMWA_CAPTION_COLOR */, &caption, sizeof(caption));
  MONITORINFO mi = {sizeof(MONITORINFO)};
  if (!GetMonitorInfo(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST), &mi)) return;
  const int dpi = static_cast<int>(GetDpiForWindow(hwnd));
  const int aw = mi.rcWork.right - mi.rcWork.left, ah = mi.rcWork.bottom - mi.rcWork.top;
  int ww = MulDiv(1280, dpi, 96), wh = MulDiv(820, dpi, 96);
  if (ww > aw) ww = aw;
  if (wh > ah) wh = ah;
  SetWindowPos(hwnd, nullptr, mi.rcWork.left + (aw - ww) / 2, mi.rcWork.top + (ah - wh) / 2, ww, wh,
               SWP_NOZORDER | SWP_NOACTIVATE);
}

inline void SetupSlajdScreen(flutter::BinaryMessenger* messenger, HWND hwnd) {
  SetupSlajdWindow(hwnd);
  static std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel;
  channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "slajd/screen", &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler(
      [hwnd](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        const bool* arg = call.arguments() ? std::get_if<bool>(call.arguments()) : nullptr;
        const bool on = arg && *arg;
        if (call.method_name() == "keepAwake") {
          SetThreadExecutionState(on ? (ES_CONTINUOUS | ES_DISPLAY_REQUIRED | ES_SYSTEM_REQUIRED) : ES_CONTINUOUS);
          result->Success();
        } else if (call.method_name() == "fullscreen") {
          SlajdFullscreen(hwnd, on);
          result->Success();
        } else {
          result->NotImplemented();
        }
      });
}
