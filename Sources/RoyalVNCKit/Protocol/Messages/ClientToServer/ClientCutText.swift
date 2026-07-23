#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension VNCProtocol {
	struct ClientCutText: VNCSendableMessage {
		let messageType: UInt8 = 6

		static let stringEncoding: String.Encoding = .isoLatin1

		let text: String
	}
}

extension VNCProtocol.ClientCutText {
	var data: Data {
		var textData = text.data(using: .isoLatin1)
		if textData == nil {
			textData = text.data(using: .utf8)
		}
		var finalData = textData ?? .init()
		var textLength = finalData.count

		if textLength > UInt32.max {
			textLength = .init(UInt32.max)
			finalData = .init(finalData.subdata(in: 0..<textLength))
		}

		let length = 8 + textLength

		var data = Data(capacity: length)

		data.append(messageType)
		data.appendPadding(length: 3)

		data.append(UInt32(textLength), bigEndian: true)
		data.append(contentsOf: finalData)

		guard data.count == length else {
			fatalError("VNCProtocol.ClientCutText data.count (\(data.count)) != \(length)")
		}

		return data
	}

	func send(connection: NetworkConnectionWriting) async throws {
		try await connection.write(data: data)
	}
}

extension VNCProtocol {
	struct ExtendedClientCutText: VNCSendableMessage {
		let messageType: UInt8 = 6
		let length: Int32
		let flags: UInt32
		let payload: Data

		var data: Data {
			var data = Data(capacity: 12 + payload.count)
			data.append(messageType)
			data.appendPadding(length: 3)
			data.append(length, bigEndian: true)
			data.append(flags, bigEndian: true)
			data.append(payload)
			return data
		}

		func send(connection: NetworkConnectionWriting) async throws {
			try await connection.write(data: data)
		}
	}
}
