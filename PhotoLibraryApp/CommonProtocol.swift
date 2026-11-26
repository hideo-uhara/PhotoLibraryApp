//
// CommonProtocol.swift
//

import Photos
import Cocoa

@MainActor protocol CommonProtocol {
	func showDialog(message: String)
	func showDialog(message: String, callback: (NSApplication.ModalResponse) -> Void)
}

extension CommonProtocol {
	
	func showDialog(message: String) {
		self.showDialog(message: message, callback: { _ in })
	}
	
	func showDialog(message: String, callback: (NSApplication.ModalResponse) -> Void) {
		let alert: NSAlert = NSAlert()
		
		alert.messageText = NSLocalizedString("Confirmation", comment: "")
		alert.informativeText = message
		alert.alertStyle = .warning
		alert.addButton(withTitle: NSLocalizedString("OK", comment: ""))
		
		callback(alert.runModal())
	}
}
