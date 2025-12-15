import AppKit
import QuartzCore

class ClockView: NSView {
    // Analog clock layers
    private var faceLayer: CAShapeLayer?
    private var hourHandLayer: CAShapeLayer?
    private var minuteHandLayer: CAShapeLayer?
    private var secondHandLayer: CAShapeLayer?
    private var centerDotLayer: CAShapeLayer?

    // Digital clock layer
    private var digitalTextLayer: CATextLayer?

    private var updateTimer: Timer?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    private func setupView() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        updateStyle()
    }

    func updateStyle() {
        // Remove all sublayers
        layer?.sublayers?.forEach { $0.removeFromSuperlayer() }

        switch Preferences.shared.clockStyle {
        case .analog:
            setupAnalogClock()
        case .digital:
            setupDigitalClock()
        }

        updateDisplay()
    }

    // MARK: - Analog Clock Setup

    private func setupAnalogClock() {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = min(bounds.width, bounds.height) / 2 - 10

        // Clock face (circle)
        faceLayer = CAShapeLayer()
        let facePath = NSBezierPath(ovalIn: CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
        faceLayer?.path = facePath.cgPath
        faceLayer?.fillColor = NSColor.black.withAlphaComponent(0.3).cgColor
        faceLayer?.strokeColor = NSColor.white.withAlphaComponent(0.8).cgColor
        faceLayer?.lineWidth = 2
        layer?.addSublayer(faceLayer!)

        // Hour markers
        for i in 0..<12 {
            let angle = CGFloat(i) * .pi / 6 - .pi / 2
            let markerLayer = CAShapeLayer()

            let innerRadius = radius - 15
            let outerRadius = radius - 5

            let startPoint = CGPoint(
                x: center.x + innerRadius * cos(angle),
                y: center.y + innerRadius * sin(angle)
            )
            let endPoint = CGPoint(
                x: center.x + outerRadius * cos(angle),
                y: center.y + outerRadius * sin(angle)
            )

            let path = NSBezierPath()
            path.move(to: startPoint)
            path.line(to: endPoint)

            markerLayer.path = path.cgPath
            markerLayer.strokeColor = NSColor.white.withAlphaComponent(0.8).cgColor
            markerLayer.lineWidth = i % 3 == 0 ? 3 : 1.5
            layer?.addSublayer(markerLayer)
        }

        // Hour hand
        hourHandLayer = createHandLayer(
            length: radius * 0.5,
            width: 6,
            color: NSColor.white.cgColor
        )
        hourHandLayer?.position = center
        layer?.addSublayer(hourHandLayer!)

        // Minute hand
        minuteHandLayer = createHandLayer(
            length: radius * 0.7,
            width: 4,
            color: NSColor.white.cgColor
        )
        minuteHandLayer?.position = center
        layer?.addSublayer(minuteHandLayer!)

        // Second hand
        secondHandLayer = createHandLayer(
            length: radius * 0.8,
            width: 2,
            color: NSColor.systemRed.cgColor
        )
        secondHandLayer?.position = center
        layer?.addSublayer(secondHandLayer!)

        // Center dot
        centerDotLayer = CAShapeLayer()
        let dotPath = NSBezierPath(ovalIn: CGRect(
            x: center.x - 5,
            y: center.y - 5,
            width: 10,
            height: 10
        ))
        centerDotLayer?.path = dotPath.cgPath
        centerDotLayer?.fillColor = NSColor.white.cgColor
        layer?.addSublayer(centerDotLayer!)
    }

    private func createHandLayer(length: CGFloat, width: CGFloat, color: CGColor) -> CAShapeLayer {
        let handLayer = CAShapeLayer()

        let path = NSBezierPath()
        path.move(to: CGPoint(x: 0, y: -length * 0.1))
        path.line(to: CGPoint(x: 0, y: length))

        handLayer.path = path.cgPath
        handLayer.strokeColor = color
        handLayer.lineWidth = width
        handLayer.lineCap = .round
        handLayer.anchorPoint = CGPoint(x: 0.5, y: 0.1)

        return handLayer
    }

    // MARK: - Digital Clock Setup

    private func setupDigitalClock() {
        digitalTextLayer = CATextLayer()
        digitalTextLayer?.frame = bounds
        digitalTextLayer?.alignmentMode = .center
        digitalTextLayer?.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0

        // Background
        let backgroundLayer = CAShapeLayer()
        let backgroundPath = NSBezierPath(roundedRect: bounds.insetBy(dx: 10, dy: 60), xRadius: 15, yRadius: 15)
        backgroundLayer.path = backgroundPath.cgPath
        backgroundLayer.fillColor = NSColor.black.withAlphaComponent(0.4).cgColor
        layer?.addSublayer(backgroundLayer)

        // Font setup
        let fontSize: CGFloat = 48
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .medium)
        digitalTextLayer?.font = font
        digitalTextLayer?.fontSize = fontSize
        digitalTextLayer?.foregroundColor = NSColor.white.cgColor

        layer?.addSublayer(digitalTextLayer!)
    }

    // MARK: - Update Display

    func startUpdating() {
        stopUpdating()
        updateDisplay()

        updateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateDisplay()
        }
        RunLoop.main.add(updateTimer!, forMode: .common)
    }

    func stopUpdating() {
        updateTimer?.invalidate()
        updateTimer = nil
    }

    private func updateDisplay() {
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.hour, .minute, .second], from: now)

        guard let hour = components.hour,
              let minute = components.minute,
              let second = components.second else { return }

        switch Preferences.shared.clockStyle {
        case .analog:
            updateAnalogClock(hour: hour, minute: minute, second: second)
        case .digital:
            updateDigitalClock(hour: hour, minute: minute, second: second)
        }
    }

    private func updateAnalogClock(hour: Int, minute: Int, second: Int) {
        // Calculate angles (0 is at top, rotating clockwise)
        let secondAngle = CGFloat(second) / 60.0 * .pi * 2
        let minuteAngle = (CGFloat(minute) + CGFloat(second) / 60.0) / 60.0 * .pi * 2
        let hourAngle = (CGFloat(hour % 12) + CGFloat(minute) / 60.0) / 12.0 * .pi * 2

        // Apply rotations (no animation for smooth movement)
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        hourHandLayer?.transform = CATransform3DMakeRotation(hourAngle, 0, 0, 1)
        minuteHandLayer?.transform = CATransform3DMakeRotation(minuteAngle, 0, 0, 1)
        secondHandLayer?.transform = CATransform3DMakeRotation(secondAngle, 0, 0, 1)

        CATransaction.commit()
    }

    private func updateDigitalClock(hour: Int, minute: Int, second: Int) {
        let timeString: String
        if Preferences.shared.showSeconds {
            timeString = String(format: "%02d:%02d:%02d", hour, minute, second)
        } else {
            timeString = String(format: "%02d:%02d", hour, minute)
        }

        digitalTextLayer?.string = timeString
    }

    override func layout() {
        super.layout()
        updateStyle()
    }
}

// MARK: - NSBezierPath Extension for CGPath

extension NSBezierPath {
    var cgPath: CGPath {
        let path = CGMutablePath()
        var points = [CGPoint](repeating: .zero, count: 3)

        for i in 0..<elementCount {
            let type = element(at: i, associatedPoints: &points)
            switch type {
            case .moveTo:
                path.move(to: points[0])
            case .lineTo:
                path.addLine(to: points[0])
            case .curveTo:
                path.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .closePath:
                path.closeSubpath()
            case .cubicCurveTo:
                path.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .quadraticCurveTo:
                path.addQuadCurve(to: points[1], control: points[0])
            @unknown default:
                break
            }
        }

        return path
    }
}
