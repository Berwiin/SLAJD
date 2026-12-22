import Cocoa
import FlutterMacOS
import IOKit.pwr_mgt

class MainFlutterWindow: NSWindow {
  private var channel: FlutterMethodChannel?
  private var assertion: IOPMAssertionID = 0
  private var awake = false
  private var wantFull = false

  override func awakeFromNib() {
    let controller = FlutterViewController()
    self.contentViewController = controller
    // Okno na sirku, tmava lista v barve aplikace.
    let area = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1280, height: 800)
    self.setContentSize(NSSize(width: min(1280, area.width), height: min(800, area.height - 28)))
    self.minSize = NSSize(width: 1000, height: 640)
    self.appearance = NSAppearance(named: .darkAqua)
    self.titlebarAppearsTransparent = true
    self.backgroundColor = NSColor(srgbRed: 7 / 255, green: 8 / 255, blue: 10 / 255, alpha: 1)
    self.collectionBehavior.insert(.fullScreenPrimary)
    self.center()
    self.setFrameAutosaveName("SLAJD")
    RegisterGeneratedPlugins(registry: controller)

    let ch = FlutterMethodChannel(name: "slajd/screen", binaryMessenger: controller.engine.binaryMessenger)
    ch.setMethodCallHandler { [weak self] call, result in
      let on = (call.arguments as? Bool) ?? false
      switch call.method {
      case "keepAwake":
        self?.setAwake(on)
        result(nil)
      case "fullscreen":
        self?.wantFull = on
        self?.syncFull()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch

    // Behem animace macOS dalsi prepnuti ignoruje, proto se stav po ni srovna.
    let nc = NotificationCenter.default
    nc.addObserver(self, selector: #selector(entered), name: NSWindow.didEnterFullScreenNotification, object: self)
    nc.addObserver(self, selector: #selector(exited), name: NSWindow.didExitFullScreenNotification, object: self)
    super.awakeFromNib()
  }

  private var byApp = false

  private func syncFull() {
    if wantFull != styleMask.contains(.fullScreen) {
      byApp = true
      toggleFullScreen(nil)
    }
  }

  @objc private func entered() {
    if byApp && !wantFull { DispatchQueue.main.async { self.syncFull() } } else { byApp = false }
  }

  @objc private func exited() {
    if byApp && wantFull { DispatchQueue.main.async { self.syncFull() } } else { byApp = false }
  }

  private func setAwake(_ on: Bool) {
    if on == awake { return }
    if on {
      let r = IOPMAssertionCreateWithName(
        kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
        IOPMAssertionLevel(kIOPMAssertionLevelOn), "SLAJD" as CFString, &assertion)
      awake = r == kIOReturnSuccess
    } else {
      IOPMAssertionRelease(assertion)
      awake = false
    }
  }
}
