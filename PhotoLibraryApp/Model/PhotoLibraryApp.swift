//
// PhotoLibraryApp.swift
//

import Photos
import Cocoa

struct ChangeDetailsMessage: NotificationCenter.MainActorMessage {
	typealias Subject = AnyObject
	
	let changeDetails: PHFetchResultChangeDetails<PHAsset>
	
	init(changeDetails: PHFetchResultChangeDetails<PHAsset>) {
		self.changeDetails = changeDetails
	}
}

// MVCのモデル
@MainActor class PhotoLibraryApp: NSObject, CommonProtocol {
	static let shared: PhotoLibraryApp = PhotoLibraryApp()
	
	var photoAssets: PHFetchResult<PHAsset>! = nil
	
	// インスタンス生成禁止
	private override init() {
	}
	
	// staticで保持しているのみなので呼ばれることはない
	isolated deinit {
		// 写真ライブラリの変更監視終了
		PHPhotoLibrary.shared().unregisterChangeObserver(self)
	}
	
	func fetchAssetsAfterAuthorization(completionHandler: @MainActor @escaping (Bool) -> Void) {
		
		//
		// ステータスのリセット方法
		// $ tccutil reset Photos com.mac.uhara.PhotoLibraryApp
		//
		let status: PHAuthorizationStatus = if #available(macOS 11.0, *) {
			PHPhotoLibrary.authorizationStatus(for: .readWrite)
		} else {
			PHPhotoLibrary.authorizationStatus()
		}
		
		switch status {
		case .authorized:
			self.fetchAssets()
			completionHandler(true)
			
		case .denied:
			completionHandler(false)
		case .notDetermined:
			if #available(macOS 11.0, *) {
				Task {
					let newStatus: PHAuthorizationStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
					
					switch newStatus {
					case .authorized:
						self.fetchAssets()
						completionHandler(true)
					default:
						completionHandler(false)
					}
				}
			} else {
				PHPhotoLibrary.requestAuthorization { (newStatus) in
					switch newStatus {
					case .authorized:
						Task { @MainActor in
							self.fetchAssets()
							completionHandler(true)
						}
					default:
						Task { @MainActor in
							completionHandler(false)
						}
					}
				}
			}
		default:
			self.showDialog(message: NSLocalizedString("Photo Library are unavailable.", comment: ""))
		}

	}
	
}

private extension PhotoLibraryApp {
	
	func fetchAssets() {
		let fetchOptions: PHFetchOptions = PHFetchOptions()
		
		//fetchOptions.fetchLimit = 1000
		fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
		//fetchOptions.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
		//fetchOptions.includeAssetSourceTypes = [.typeUserLibrary, .typeCloudShared, .typeiTunesSynced]
		fetchOptions.includeAssetSourceTypes = [.typeUserLibrary]
		
		// 写真アセット取得
		self.photoAssets = PHAsset.fetchAssets(with: .image, options: fetchOptions)
		
		// 写真ライブラリの変更監視開始
		PHPhotoLibrary.shared().register(self)
	}
}

nonisolated extension PhotoLibraryApp: PHPhotoLibraryChangeObserver {
	
	func photoLibraryDidChange(_ changeInstance: PHChange) {
		#if DEBUG
		//NSLog("photoLibraryDidChange")
		#endif
		
		Task { @MainActor in
			if self.photoAssets == nil {
				return
			}
			
			guard let changeDetails = changeInstance.changeDetails(for: self.photoAssets) else {
				return
			}
			
			#if DEBUG
			//print(changeDetails.removedObjects)
			//print(changeDetails.insertedObjects)
			//print(changeDetails.changedObjects)
			#endif
			
			self.photoAssets = changeDetails.fetchResultAfterChanges
			
			NotificationCenter.default.post(ChangeDetailsMessage(changeDetails: changeDetails), subject: self)
		}
	}
	
}
