//
// AppDelegate.swift
//

import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate, CommonProtocol {
	
	func applicationDidFinishLaunching(_ aNotification: Notification) {
		
		PhotoLibraryApp.shared.fetchAssetsAfterAuthorization(completionHandler: { success in
			if success {
				self.newDocument(self)
			} else {
				// 写真ライブラリの許可がない場合は、ダイアログを表示して設定アプリを表示後アプリ自体は終了(設定を変更してもアプリを再起動しないと反映されないため)

				let message: String = if #available(macOS 13.0, *) {
					NSLocalizedString("Please give permission to your photos in Privacy & Security in System Settings.", comment: "")
				} else {
					NSLocalizedString("Please give permission to your photos in Security & Privacy in System Preferences.", comment: "")
				}
				
				self.showDialog(message: message, callback: { (modalResponse) in
					if modalResponse == .alertFirstButtonReturn {
						
						let url: URL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Photos")!
						
						NSWorkspace.shared.open(url)
						
						NSApp.terminate(self)
					}
				})
			}
		})
	}

	func applicationWillTerminate(_ aNotification: Notification) {
	}

	func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
		return true
	}
	
	@IBAction func newDocument(_ sender: Any?) {
		let windowController: WindowController = NSStoryboard(name: "Main", bundle: nil).instantiateController(withIdentifier: "WindowController") as! WindowController
		
		WindowController.WindowControllers.append(windowController)
		WindowController.NextWindowTopLeft = windowController.window!.cascadeTopLeft(from: WindowController.NextWindowTopLeft)
		windowController.showWindow(self)
	}
	
}

