#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

#if canImport(CoreGraphics)
import CoreGraphics
#endif

#if canImport(ObjectiveC)
@objc(VNCScreen)
#endif
public final class VNCScreen: NSObjectOrAnyObject {
#if canImport(ObjectiveC)
    @objc
#endif
	public let id: UInt32

	public let frame: VNCRegion

	init(id: UInt32,
		 frame: VNCRegion) {
		self.id = id
		self.frame = frame
	}
}

#if canImport(CoreGraphics)
public extension VNCScreen {
#if canImport(ObjectiveC)
    @objc
#endif
	var cgFrame: CGRect {
		frame.cgRect
	}
}
#endif

// MARK: - Equatable
extension VNCScreen {
	public static func ==(lhs: VNCScreen, rhs: VNCScreen) -> Bool {
		return lhs.id == rhs.id && lhs.frame == rhs.frame
	}
}

#if canImport(ObjectiveC)
// MARK: - NSObject overrides
extension VNCScreen {
	public override func isEqual(_ object: Any?) -> Bool {
		guard let otherScreen = object as? VNCScreen else {
			return false
		}
		return self == otherScreen
	}

	public override var hash: Int {
		var hasher = Hasher()
		hasher.combine(id)
		hasher.combine(frame)
		return hasher.finalize()
	}
}
#endif

extension VNCScreen {
	convenience init(screen: VNCProtocol.Screen) {
		let id = screen.id
		let frame = VNCRegion(x: screen.xPosition, y: screen.yPosition,
							  width: screen.width, height: screen.height)

		self.init(id: id, frame: frame)
	}
}
