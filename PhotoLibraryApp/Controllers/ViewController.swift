//
// ViewController.swift
//

import Photos
import Cocoa

class ProgressIndicator: NSProgressIndicator {
	static let Tag: Int = 100
	
	override var tag: Int {
		get { return ProgressIndicator.Tag }
		set {}
	}
}

class PHAssetItem: NSObject {
	var phAsset: PHAsset
	var imageInvalid: Bool = true
	var image: NSImage! = nil
	
	init(phAsset: PHAsset) {
		self.phAsset = phAsset
	}
}

class ImageTableCellView: NSTableCellView {
	var phAssetItem: PHAssetItem! = nil
	var phImageRequestID: PHImageRequestID! = nil
	
	override func prepareForReuse() {
		super.prepareForReuse()
		
		self.phAssetItem = nil
		
		if self.phImageRequestID != nil {
			PHImageManager.default().cancelImageRequest(self.phImageRequestID)
			self.phImageRequestID = nil
		}
		
		let iconImageView: NSImageView = self.viewWithTag(1) as! NSImageView
		let progressIndicator: NSProgressIndicator = self.viewWithTag(ProgressIndicator.Tag) as! NSProgressIndicator
		
		iconImageView.image = nil
		progressIndicator.stopAnimation(self)
	}
}

class ViewController: NSViewController {
	var imageSize: CGFloat = 64.0
	var phAssetItemList: [PHAssetItem] = []
	
	@IBOutlet var tableView: NSTableView!
	
	isolated deinit {
		#if DEBUG
		//NSLog("[D]ViewController:deinit")
		#endif
		
		NotificationCenter.default.removeObserver(self, name: PhotoLibraryApp.PhotoLibraryDidChangeNotification, object: nil)
	}
	
	override func viewDidLoad() {
		super.viewDidLoad()
		
		for i: Int in 0..<PhotoLibraryApp.shared.photoAssets.count {
			let phAsset: PHAsset = PhotoLibraryApp.shared.photoAssets.object(at: i)
			
			self.phAssetItemList.append(PHAssetItem(phAsset: phAsset))
		}
		
		let imageColumn: NSTableColumn = self.tableView.tableColumns[0]
		
		imageColumn.minWidth = 64.0 + 10.0 * 2.0
		imageColumn.width = imageColumn.minWidth
		imageColumn.maxWidth = imageColumn.minWidth
		self.tableView.sizeToFit()
		
		
		// フォトライブラリ変更通知検知開始
		NotificationCenter.default.addObserver(self, selector: #selector(photoLibraryDidChange), name: PhotoLibraryApp.PhotoLibraryDidChangeNotification, object: nil)
	}

	override var representedObject: Any? {
		didSet {
		}
	}
	
	@IBAction func sliderAction(_ sender: NSSlider) {
		self.imageSize = CGFloat(sender.integerValue)
		
		let imageColumn: NSTableColumn = self.tableView.tableColumns[0]
		
		imageColumn.minWidth = self.imageSize + 10.0 * 2.0
		imageColumn.width = imageColumn.minWidth
		imageColumn.maxWidth = imageColumn.minWidth
		self.tableView.sizeToFit()
		
		for phAssetItem: PHAssetItem in self.phAssetItemList {
			phAssetItem.imageInvalid = true
		}
		
		let allRowIndexes: IndexSet = IndexSet(integersIn:0..<self.tableView.numberOfRows)
		
		self.tableView.reloadData(forRowIndexes: allRowIndexes, columnIndexes: IndexSet(integer: 0))
		NSAnimationContext.beginGrouping()
		NSAnimationContext.current.duration = 0
		self.tableView.noteHeightOfRows(withIndexesChanged: allRowIndexes)
		NSAnimationContext.endGrouping()
		
	}
	
}

extension ViewController: NSTableViewDataSource {
	
	func numberOfRows(in tableView: NSTableView) -> Int {
		return PhotoLibraryApp.shared.photoAssets.count
	}
	
}

extension ViewController: NSTableViewDelegate {
	
	func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
		return self.imageSize + 10.0 * 2.0
	}
	
	func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
		let phAssetItem: PHAssetItem = self.phAssetItemList[row]
		
		if tableColumn?.identifier.rawValue == "ImageColumn" {
			let imageTableCellView: ImageTableCellView = tableView.makeView(withIdentifier: NSUserInterfaceItemIdentifier(rawValue: "ImageTableCellView"), owner: nil) as! ImageTableCellView
			let iconImageView: NSImageView = imageTableCellView.viewWithTag(1) as! NSImageView
			let progressIndicator: NSProgressIndicator = imageTableCellView.viewWithTag(ProgressIndicator.Tag) as! NSProgressIndicator
			
			imageTableCellView.phAssetItem = phAssetItem
			
			iconImageView.image = phAssetItem.image
			
			if phAssetItem.imageInvalid {
				progressIndicator.startAnimation(self)
				
				let options: PHImageRequestOptions = PHImageRequestOptions()
				
				options.version = .current
				options.deliveryMode = .highQualityFormat // Photos provides only the highest-quality image available, regardless of how much time it takes to load.
				options.isSynchronous = false // 非同期
				options.isNetworkAccessAllowed = false // iCloudにある写真は取得なし
				
				imageTableCellView.phImageRequestID = PHImageManager.default().requestImage(for: phAssetItem.phAsset, targetSize: CGSize(width: self.imageSize, height: self.imageSize), contentMode: .aspectFit, options: options) { (image, info) in
					
					// isSynchronous=falseで非同期なので、メインスレッドで実行される。
					// A block that is called exactly once either synchronously on the current thread or asynchronously on the main thread
					
					// options.deliveryModeが.opportunisticの場合に必要
					//let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
					
					
					defer {
						imageTableCellView.phImageRequestID = nil
					}
					
					if (info?[PHImageCancelledKey] as? Bool) ?? false { // cellのprepareForReuseでキャンセルされた場合
						#if DEBUG
						NSLog("canceled.[file=%@, line=%d]", URL(withPath: #file).lastPathComponent, #line)
						#endif
						return
					}
					
					if (info?[PHImageResultIsInCloudKey] as? Bool) ?? false {
						NSLog("IsInCloud[localIdentifier=%@]", phAssetItem.phAsset.localIdentifier)
					}
					
					if let error: NSError = info?[PHImageErrorKey] as? NSError {
						NSLog("Error:%@[file=%@, line=%d]", error.localizedDescription, URL(withPath: #file).lastPathComponent, #line)
					}
					
					phAssetItem.image = image != nil ? image! : NSImage()
					phAssetItem.imageInvalid = false
					
					// 非同期なのでアイコンが取得できた時には、一覧の内容が変わっている可能性があるので、同じPHAssetItemかのチェック
					if imageTableCellView.phAssetItem === phAssetItem {
						iconImageView.image = phAssetItem.image
						progressIndicator.stopAnimation(self)
					} else {
						// 違う場合は、imageTableCellViewは再利用されている(prepareForReuseが呼ばれている)
					}
				}
			}
			
			return imageTableCellView
		}
		
		return nil
	}
	
}

extension ViewController {
 
	@objc func photoLibraryDidChange(notification: Notification) {
		guard let userInfo = notification.userInfo else {
			return
		}
		
		guard let changeDetails = userInfo["changeDetails"] as? PHFetchResultChangeDetails<PHAsset> else {
			return
		}
		
		self.tableView.beginUpdates()
		
		// 削除された写真のAsset反映
		for_removed: for removedAsset: PHAsset in changeDetails.removedObjects {
			#if DEBUG
			NSLog("removed \(removedAsset.localIdentifier)")
			#endif
			
			for i: Int in 0..<self.phAssetItemList.count {
				let phAssetItem: PHAssetItem = self.phAssetItemList[i]
				
				if phAssetItem.phAsset.localIdentifier == removedAsset.localIdentifier {
					self.phAssetItemList.remove(at: i)
					self.tableView.removeRows(at: IndexSet(integer: i), withAnimation: .slideUp)
					
					continue for_removed
				}
			}
		}
		
		// 追加された写真のAsset反映
		for_inserted: for insertedAsset: PHAsset in changeDetails.insertedObjects {
			#if DEBUG
			NSLog("inserted \(insertedAsset.localIdentifier)")
			#endif
			
			for i: Int in 0..<self.phAssetItemList.count {
				let phAssetItem: PHAssetItem = self.phAssetItemList[i]
				let date1970: Date = Date(timeIntervalSince1970: 0)
				
				if (phAssetItem.phAsset.creationDate ?? date1970) <= (insertedAsset.creationDate ?? date1970) {
					self.phAssetItemList.insert(PHAssetItem(phAsset: insertedAsset), at: i)
					self.tableView.insertRows(at: IndexSet(integer: i), withAnimation: .slideDown)
					
					continue for_inserted
				}
			}
			
			self.phAssetItemList.append(PHAssetItem(phAsset: insertedAsset))
			self.tableView.insertRows(at: IndexSet(integer: self.phAssetItemList.count - 1), withAnimation: .slideDown)
		}
		
		// 変更された写真のAsset再取得
		for_changed: for changedAsset: PHAsset in changeDetails.changedObjects {
			#if DEBUG
			//NSLog("changed \(changedAsset.localIdentifier)")
			#endif
			
			for i: Int in 0..<self.phAssetItemList.count {
				let phAssetItem: PHAssetItem = self.phAssetItemList[i]
				
				if phAssetItem.phAsset.localIdentifier == changedAsset.localIdentifier {
					phAssetItem.phAsset = changedAsset // 変更されたassetを置き換え
					phAssetItem.imageInvalid = true
					self.tableView.reloadData(forRowIndexes: IndexSet(integer: i), columnIndexes: IndexSet(integer: 0))
					
					continue for_changed
				}
			}
		}
		
		self.tableView.endUpdates()

	}
}
