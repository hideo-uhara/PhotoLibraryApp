//
// WindowController.swift
//

import Cocoa

class WindowController: NSWindowController {
	static var NextWindowTopLeft: NSPoint = NSZeroPoint
	static var WindowControllers: [NSWindowController] = []

	required init?(coder: NSCoder) {
		super.init(coder: coder)
	}
	
	deinit {
		#if DEBUG
		//NSLog("[D]WindowController:deinit")
		#endif
	}
	
	override func windowDidLoad() {
		super.windowDidLoad()
		
		if #available(macOS 26.0, *) {
			self.window?.toolbarStyle = .unified
		}
	}
	
}

extension WindowController: NSWindowDelegate {
	
	func windowWillClose(_ notification: Notification) {
		// ウィンドウコントローラを削除
		for i: Int in 0..<WindowController.WindowControllers.count {
			if WindowController.WindowControllers[i] == self {
				WindowController.WindowControllers.remove(at: i)
				break
			}
		}
    }
	
}
