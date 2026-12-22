// Cela obrazovka a zakaz zhasinani displeje pri prehravani.
#pragma once
#include <windows.h>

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

inline void SetupSlajdScreen(flutter::BinaryMessenger* messenger, HWND hwnd) {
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
