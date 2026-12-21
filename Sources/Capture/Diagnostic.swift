import Cocoa
import ScreenCaptureKit

extension Shelf {
  func checkCapture(_ remaining: Int = 2) {
    guard CGPreflightScreenCaptureAccess() else {
      print("Access not granted")
      exit(2)
    }
    SCScreenshotManager.captureImage(in: CGRect(x: 0, y: 0, width: 2, height: 2)) { image, error in
      guard image != nil else {
        print(error?.localizedDescription ?? "Failed")
        exit(3)
      }
      DispatchQueue.main.async {
        if remaining > 1 {
          self.checkCapture(remaining - 1)
        } else {
          print("Two captures succeeded")
          exit(0)
        }
      }
    }
  }
}
