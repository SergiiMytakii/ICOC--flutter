import Flutter
import UIKit
import XCTest

class RunnerTests: XCTestCase {

  @MainActor
  func testLaunchConnectsFlutterWindowScene() throws {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    )
    XCTAssertTrue(scene.delegate is FlutterSceneDelegate)
    XCTAssertTrue(scene.windows.contains { $0.rootViewController is FlutterViewController })
  }

}
