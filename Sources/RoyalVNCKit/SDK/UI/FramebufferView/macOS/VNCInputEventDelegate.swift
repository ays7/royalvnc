#if os(macOS)
import AppKit

/// Delegate that allows an external object to intercept input events (mouse and keyboard) from
/// VNCCAFramebufferView before they are forwarded to the VNC connection.
/// Return `true` to indicate the event was handled; `false` to let the view
/// handle it normally.
@objc(VNCInputEventDelegate)
public protocol VNCInputEventDelegate: AnyObject {
    @objc func vncView(_ view: VNCCAFramebufferView, mouseDown event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, mouseUp event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, mouseDragged event: NSEvent) -> Bool

    @objc func vncView(_ view: VNCCAFramebufferView, rightMouseDown event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, rightMouseUp event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, rightMouseDragged event: NSEvent) -> Bool

    @objc func vncView(_ view: VNCCAFramebufferView, otherMouseDown event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, otherMouseUp event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, otherMouseDragged event: NSEvent) -> Bool

    @objc func vncView(_ view: VNCCAFramebufferView, scrollWheel event: NSEvent) -> Bool

    @objc func vncView(_ view: VNCCAFramebufferView, mouseMoved event: NSEvent) -> Bool

    @objc func vncView(_ view: VNCCAFramebufferView, keyDown event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, keyUp event: NSEvent) -> Bool
    @objc func vncView(_ view: VNCCAFramebufferView, flagsChanged event: NSEvent) -> Bool
}

#endif
