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
    self.setContentSize(NSSize(width: 480, height: 840))
    self.minSize = NSSize(width: 400, height: 560)
    self.collectionBehavior.insert(.fullScreenPrimary)
    self.center()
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
