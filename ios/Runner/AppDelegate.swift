import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// Held while a locked session is deciding whether a quiet adapter is gone.
  private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let capacityChannel = FlutterMethodChannel(
      name: "com.cbstudio.telltale/app_storage_capacity",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    capacityChannel.setMethodCallHandler { call, result in
      guard call.method == "getAvailableBytes" else {
        result(FlutterMethodNotImplemented)
        return
      }
      do {
        let cacheURL: URL
        if let args = call.arguments as? [String: Any],
           let path = args["path"] as? String,
           !path.isEmpty {
          cacheURL = URL(fileURLWithPath: path, isDirectory: true)
        } else {
          cacheURL = try FileManager.default.url(
            for: .cachesDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
          )
        }
        let values = try cacheURL.resourceValues(
          forKeys: [.volumeAvailableCapacityForImportantUsageKey]
        )
        guard let bytes = values.volumeAvailableCapacityForImportantUsage, bytes > 0 else {
          result(FlutterError(
            code: "capacity_invalid",
            message: "Available bytes were not positive",
            details: nil
          ))
          return
        }
        result(bytes)
      } catch {
        result(FlutterError(
          code: "capacity_failed",
          message: error.localizedDescription,
          details: nil
        ))
      }
    }

    let backgroundChannel = FlutterMethodChannel(
      name: "com.cbstudio.telltale/background_execution",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    backgroundChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "begin":
        self?.beginBackgroundTime()
        result(nil)
      case "end":
        self?.endBackgroundTime()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func beginBackgroundTime() {
    guard backgroundTask == .invalid else { return }
    backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "obd-link") {
      [weak self] in
      // Time is up. iOS terminates an app that is still holding on.
      self?.endBackgroundTime()
    }
  }

  private func endBackgroundTime() {
    guard backgroundTask != .invalid else { return }
    UIApplication.shared.endBackgroundTask(backgroundTask)
    backgroundTask = .invalid
  }
}
