import AppKit

class ClockWidgetWindow: NSWindow {
    private var clockView: ClockView?
    private var isDragging = false
    private var dragStartPoint: NSPoint = .zero

    init() {
        let size = CGSize(width: 200, height: 200)

        // Get saved position or calculate a good default (top-right area)
        var position = Preferences.shared.clockWidgetPosition
        if position.x == 100 && position.y == 100 {
            // Default position - place in top-right area of screen
            if let screen = NSScreen.main {
                position = CGPoint(
                    x: screen.frame.maxX - size.width - 50,
                    y: screen.frame.maxY - size.height - 80
                )
            }
        }

        let frame = NSRect(origin: position, size: size)

        super.init(
            contentRect: frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        configureWindow()
        setupClockView()
    }

    private func configureWindow() {
        // Set to desktop level (same as video, but will be above it)
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)

        // Appear on all spaces
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        // Transparent background
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false

        // Allow mouse events for dragging
        ignoresMouseEvents = false

        // Don't show in dock or app switcher
        hidesOnDeactivate = false
    }

    private func setupClockView() {
        clockView = ClockView(frame: contentView?.bounds ?? .zero)
        clockView?.autoresizingMask = [.width, .height]

        if let clockView = clockView {
            contentView?.addSubview(clockView)
        }
    }

    func show() {
        orderBack(nil)
        clockView?.startUpdating()
    }

    func hide() {
        orderOut(nil)
        clockView?.stopUpdating()
    }

    func constrainToScreen() {
        guard let screen = NSScreen.main else { return }
        var newFrame = frame

        // Keep widget within screen bounds
        if newFrame.maxX > screen.frame.maxX {
            newFrame.origin.x = screen.frame.maxX - newFrame.width
        }
        if newFrame.minX < screen.frame.minX {
            newFrame.origin.x = screen.frame.minX
        }
        if newFrame.maxY > screen.frame.maxY {
            newFrame.origin.y = screen.frame.maxY - newFrame.height
        }
        if newFrame.minY < screen.frame.minY {
            newFrame.origin.y = screen.frame.minY
        }

        setFrame(newFrame, display: true)
        savePosition()
    }

    private func savePosition() {
        Preferences.shared.clockWidgetPosition = frame.origin
    }

    func updateClockStyle() {
        clockView?.updateStyle()
    }

    func setPosition(_ position: ClockPosition) {
        guard let screen = NSScreen.main else { return }

        let screenFrame = screen.frame
        let widgetSize = frame.size
        let padding: CGFloat = 50
        let topPadding: CGFloat = 80 // Extra padding for menu bar

        var newOrigin: CGPoint

        switch position {
        case .topLeft:
            newOrigin = CGPoint(
                x: screenFrame.minX + padding,
                y: screenFrame.maxY - widgetSize.height - topPadding
            )
        case .topCenter:
            newOrigin = CGPoint(
                x: screenFrame.midX - widgetSize.width / 2,
                y: screenFrame.maxY - widgetSize.height - topPadding
            )
        case .topRight:
            newOrigin = CGPoint(
                x: screenFrame.maxX - widgetSize.width - padding,
                y: screenFrame.maxY - widgetSize.height - topPadding
            )
        case .centerLeft:
            newOrigin = CGPoint(
                x: screenFrame.minX + padding,
                y: screenFrame.midY - widgetSize.height / 2
            )
        case .center:
            newOrigin = CGPoint(
                x: screenFrame.midX - widgetSize.width / 2,
                y: screenFrame.midY - widgetSize.height / 2
            )
        case .centerRight:
            newOrigin = CGPoint(
                x: screenFrame.maxX - widgetSize.width - padding,
                y: screenFrame.midY - widgetSize.height / 2
            )
        case .bottomLeft:
            newOrigin = CGPoint(
                x: screenFrame.minX + padding,
                y: screenFrame.minY + padding
            )
        case .bottomCenter:
            newOrigin = CGPoint(
                x: screenFrame.midX - widgetSize.width / 2,
                y: screenFrame.minY + padding
            )
        case .bottomRight:
            newOrigin = CGPoint(
                x: screenFrame.maxX - widgetSize.width - padding,
                y: screenFrame.minY + padding
            )
        }

        setFrameOrigin(newOrigin)
        savePosition()
    }

    // MARK: - Mouse Handling for Dragging

    override func mouseDown(with event: NSEvent) {
        isDragging = true
        dragStartPoint = event.locationInWindow
    }

    override func mouseDragged(with event: NSEvent) {
        guard isDragging else { return }

        let currentPoint = event.locationInWindow
        let deltaX = currentPoint.x - dragStartPoint.x
        let deltaY = currentPoint.y - dragStartPoint.y

        var newOrigin = frame.origin
        newOrigin.x += deltaX
        newOrigin.y += deltaY

        setFrameOrigin(newOrigin)
    }

    override func mouseUp(with event: NSEvent) {
        isDragging = false
        constrainToScreen()
    }
}
