#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension VNCProtocol {
	struct SetDesktopSize: VNCSendableMessage {
		let messageType: UInt8 = 251

		let width: UInt16
		let height: UInt16
	}
}

extension VNCProtocol.SetDesktopSize {
	var data: Data {
		let length = 8 + 16 // 8 bytes header + 16 bytes for 1 screen layout

		var data = Data(capacity: length)

		data.append(messageType)
		data.append(0) // pad1
		data.append(width, bigEndian: true)
		data.append(height, bigEndian: true)
		data.append(1) // numberOfScreens
		data.append(0) // pad2

		// Single screen layout
		data.append(UInt32(0), bigEndian: true) // id
		data.append(UInt16(0), bigEndian: true) // x
		data.append(UInt16(0), bigEndian: true) // y
		data.append(width, bigEndian: true)     // width
		data.append(height, bigEndian: true)    // height
		data.append(UInt32(0), bigEndian: true) // flags

		guard data.count == length else {
			fatalError("VNCProtocol.SetDesktopSize data.count (\(data.count)) != \(length)")
		}

		return data
	}

	func send(connection: NetworkConnectionWriting) async throws {
		try await connection.write(data: data)
	}
}
