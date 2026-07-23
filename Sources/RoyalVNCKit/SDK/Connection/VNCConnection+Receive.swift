#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

// MARK: - Server to Client Messages
extension VNCConnection {
	func startReceiveLoop() {
        logger.logDebug("Starting receive loop")

        receiveTask = Task(priority: taskPriority) {
			while !state.disconnectRequested,
                  connection.isReady {
				do {
					try await receive()
				} catch {
					handleBreakingError(error)
				}
			}
		}
	}
}

private extension VNCConnection {
	func receive() async throws {
		guard !state.disconnectRequested else {
			// Just ignore, since disconnect has already been requested
			return
		}

        guard connection.isReady else {
			throw VNCError.connection(.notReady)
		}

		let serverToClientMessage = try await VNCProtocol.ServerToClientMessage.receive(connection: connection)

		try await didReceive(messageType: serverToClientMessage.messageType)
	}

	func didReceive(messageType: UInt8) async throws {
		switch messageType {
			case VNCProtocol.FramebufferUpdate.messageType:
				try await handleFramebufferUpdateMessage()

			case VNCProtocol.SetColourMapEntries.messageType:
				try await handleSetColourMapEntriesMessage()

			case VNCProtocol.ServerCutText.messageType:
				try await handleServerCutTextMessage()

			case VNCProtocol.Bell.messageType:
				try await handleBellMessage()

			case VNCProtocol.EndOfContinuousUpdates.messageType:
				try await handleEndOfContinuousUpdatesMessage()

			default:
				throw VNCError.protocol(.unsupportedServerToClientMessage(messageType: messageType))
		}
	}

	func handleFramebufferUpdateMessage() async throws {
		guard let framebuffer = framebuffer else {
			throw VNCError.protocol(.framebufferUpdateReceivedWithoutFramebuffer)
		}

		logger.logDebug("Receiving Framebuffer Update")

		let framebufferUpdate = try await VNCProtocol.FramebufferUpdate.receive(connection: connection,
																				framebuffer: framebuffer,
																				encodings: encodings,
																				logger: logger)

		logger.logDebug("Received Framebuffer Update: \(framebufferUpdate)")

		/*
		// Write out the framebuffer for testing purposes
		try framebuffer.writeSurface()
		*/

		try await sendFramebufferUpdateRequest()
	}

	func handleSetColourMapEntriesMessage() async throws {
		guard let framebuffer = framebuffer else {
			throw VNCError.protocol(.setColourMapEntriesReceivedWithoutFramebuffer)
		}

		logger.logDebug("Receiving Colour Map Entries")

		let colourMapEntries = try await VNCProtocol.SetColourMapEntries.receive(connection: connection,
																				 logger: logger)

		logger.logDebug("Received Colour Map Entries")

		framebuffer.updateColorMap(colourMapEntries)
	}

	func handleServerCutTextMessage() async throws {
		logger.logDebug("Receiving Clipboard Text from Server")

		let serverCutText = try await VNCProtocol.ServerCutText.receive(connection: connection,
																		logger: logger)

		logger.logDebug("Received Clipboard Text from Server")

		guard settings.isClipboardRedirectionEnabled else { return }

		if let extended = serverCutText.extended {
			if extended.serverCapabilities != nil {
				state.serverSupportsExtendedClipboard = true

				var capsPayload = Data()
				capsPayload.append(UInt32(0), bigEndian: true)

				let capsMessage = VNCProtocol.ExtendedClientCutText(
					length: -8,
					flags: VNCProtocol.ServerCutText.ExtendedServerCutText.Action.caps.rawValue |
						   VNCProtocol.ServerCutText.ExtendedServerCutText.Action.request.rawValue |
						   VNCProtocol.ServerCutText.ExtendedServerCutText.Action.notify.rawValue |
						   VNCProtocol.ServerCutText.ExtendedServerCutText.Action.provide.rawValue |
						   VNCProtocol.ServerCutText.ExtendedServerCutText.Format.text.rawValue,
					payload: capsPayload
				)

				try await sendMessage(capsMessage)
			} else if extended.actions.contains(.request) {
				let textToProvide = clipboard.text ?? ""
				let utf8Data = textToProvide.data(using: .utf8) ?? .init()

				var payload = Data()
				payload.append(UInt32(utf8Data.count), bigEndian: true)
				payload.append(utf8Data)

				let zlibStream = ZlibStream()
				if let compressedPayload = try? zlibStream.compressedData(uncompressedData: payload) {
					let provideMessage = VNCProtocol.ExtendedClientCutText(
						length: -.init(4 + compressedPayload.count),
						flags: VNCProtocol.ServerCutText.ExtendedServerCutText.Action.provide.rawValue |
							   VNCProtocol.ServerCutText.ExtendedServerCutText.Format.text.rawValue,
						payload: compressedPayload
					)

					try await sendMessage(provideMessage)
				}
			} else if extended.actions.contains(.notify) {
				if extended.formats.contains(.text) {
					let requestMessage = VNCProtocol.ExtendedClientCutText(
						length: -4,
						flags: VNCProtocol.ServerCutText.ExtendedServerCutText.Action.request.rawValue |
							   VNCProtocol.ServerCutText.ExtendedServerCutText.Format.text.rawValue,
						payload: Data()
					)

					try await sendMessage(requestMessage)
				}
			} else if extended.actions.contains(.provide) {
				clipboard.text = serverCutText.text
			}
		} else {
			clipboard.text = serverCutText.text
		}
	}

	func handleBellMessage() async throws {
		logger.logDebug("Receiving Bell Message from Server")

		_ = try await VNCProtocol.Bell.receive(connection: connection,
											   logger: logger)

		logger.logDebug("Received Bell Message from Server")

		systemSound.play()
	}

	func handleEndOfContinuousUpdatesMessage() async throws {
		let first = !state.areContinuousUpdatesSupported

		state.areContinuousUpdatesSupported = true
		state.areContinuousUpdatesEnabled = false

		if first {
			logger.logDebug("Continuous Updates supported (server sent EndOfContinuousUpdates)")
		} else {
			logger.logDebug("Disabling Continuous Updates")
		}

		try await sendFramebufferUpdateRequest()
	}
}
