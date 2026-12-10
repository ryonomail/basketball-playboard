import SwiftUI
import UIKit

struct PlayerMarkerView: View {
    let player: Player
    let isSelected: Bool
    var scale: CGFloat = 1.0
    var showArms: Bool = true
    var isDragging: Bool = false
    var isHighlighted: Bool = false

    private var teamColor: Color { Theme.team(player.team) }
    private var bodySize: CGFloat { MarkerMetrics.bodyRadius(scale) * 2 }
    private var armsFrame: CGFloat { 40 * scale }
    private var outerFrame: CGFloat { 90 * scale }

    var body: some View {
        ZStack {
            if isHighlighted {
                Circle()
                    .fill(Theme.highlight.opacity(0.28))
                    .overlay(Circle().stroke(Theme.highlight, lineWidth: 3))
                    .frame(width: bodySize + 16 * scale, height: bodySize + 16 * scale)
                    .shadow(color: Theme.highlight.opacity(0.8), radius: 6 * scale)
            }

            if showArms {
                ArmsShape()
                    .stroke(teamColor, style: StrokeStyle(lineWidth: 5 * scale, lineCap: .round))
                    .frame(width: armsFrame, height: armsFrame)
                    .rotationEffect(.radians(player.facing))
            }

            Circle()
                .fill(
                    RadialGradient(
                        colors: [teamColor.mix(with: .white, by: 0.35), teamColor, teamColor.mix(with: .black, by: 0.2)],
                        center: .init(x: 0.35, y: 0.3),
                        startRadius: 0,
                        endRadius: bodySize * 0.75
                    )
                )
                .frame(width: bodySize, height: bodySize)
                .overlay(
                    Circle()
                        .stroke(isSelected ? Theme.highlight : Color.white, lineWidth: isSelected ? 3 : 2)
                )
                .overlay(
                    Text(player.number)
                        .font(.system(size: 14 * scale, weight: .heavy, design: .rounded))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .padding(.horizontal, 2 * scale)
                        .foregroundColor(.white)
                )
        }
        .scaleEffect(isDragging ? 1.12 : 1.0)
        .shadow(color: .black.opacity(isDragging ? 0.35 : 0.25),
                radius: (isDragging ? 6 : 2) * scale, x: 0, y: (isDragging ? 4 : 1) * scale)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isDragging)
        .animation(.easeOut(duration: 0.15), value: isHighlighted)
        .frame(width: outerFrame, height: outerFrame)
    }
}

struct ArmsShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let bodyR: CGFloat = rect.width * 0.37
        let armLen: CGFloat = rect.width * 0.55
        let spread: CGFloat = .pi / 3.2

        let lStartX = cx + bodyR * sin(-spread)
        let lStartY = cy - bodyR * cos(-spread)
        let lEndX = cx + (bodyR + armLen) * sin(-spread)
        let lEndY = cy - (bodyR + armLen) * cos(-spread)
        path.move(to: CGPoint(x: lStartX, y: lStartY))
        path.addLine(to: CGPoint(x: lEndX, y: lEndY))

        let rStartX = cx + bodyR * sin(spread)
        let rStartY = cy - bodyR * cos(spread)
        let rEndX = cx + (bodyR + armLen) * sin(spread)
        let rEndY = cy - (bodyR + armLen) * cos(spread)
        path.move(to: CGPoint(x: rStartX, y: rStartY))
        path.addLine(to: CGPoint(x: rEndX, y: rEndY))

        return path
    }
}

struct InteractivePlayerView: View {
    let player: Player
    let isSelected: Bool
    let screenPosition: CGPoint
    var scale: CGFloat = 1.0
    var interactive: Bool = true
    var showArms: Bool = true
    var isHighlighted: Bool = false
    var onMove: ((CGPoint) -> Void)? = nil
    var onRotate: ((Double) -> Void)? = nil
    var onMoveEnd: (() -> Void)? = nil

    @State private var gestureMode: GestureMode = .undecided
    @State private var grabOffset: CGSize = .zero
    @State private var rotationOffset: Double = 0

    private enum GestureMode {
        case undecided, move, rotate
    }

    private static let armSpread: Double = .pi / 3.2

    private var bodyRadius: CGFloat { MarkerMetrics.bodyRadius(scale) }
    private var hitRadius: CGFloat { max(28, bodyRadius + 14) }
    /// Inside this radius a drag always moves the player.
    private var moveRadius: CGFloat { bodyRadius + 6 * scale }
    private var handReach: CGFloat { MarkerMetrics.handReach(scale) }
    private var armHitRadius: CGFloat { max(12, 10 * scale) }

    private func handPoint(_ side: Double, reach: CGFloat) -> CGPoint {
        let a = player.facing + side * Self.armSpread
        return CGPoint(x: screenPosition.x + reach * CGFloat(sin(a)),
                       y: screenPosition.y - reach * CGFloat(cos(a)))
    }

    /// Body circle plus, when arms are shown, the area around both arms.
    private var hitShape: Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: screenPosition.x - hitRadius, y: screenPosition.y - hitRadius,
                                   width: hitRadius * 2, height: hitRadius * 2))
        if showArms {
            for side in [-1.0, 1.0] {
                for f: CGFloat in [0.65, 1.0] {
                    let p = handPoint(side, reach: handReach * f)
                    path.addEllipse(in: CGRect(x: p.x - armHitRadius, y: p.y - armHitRadius,
                                               width: armHitRadius * 2, height: armHitRadius * 2))
                }
            }
        }
        return path
    }

    private func isNearArm(_ location: CGPoint) -> Bool {
        guard showArms else { return false }
        let d = hypot(location.x - screenPosition.x, location.y - screenPosition.y)
        guard d > moveRadius, d <= handReach + armHitRadius else { return false }
        let angle = atan2(Double(location.x - screenPosition.x), Double(screenPosition.y - location.y))
        for side in [-1.0, 1.0] {
            var diff = angle - (player.facing + side * Self.armSpread)
            diff = atan2(sin(diff), cos(diff))
            if abs(diff) < .pi / 5 { return true }
        }
        return false
    }

    var body: some View {
        PlayerMarkerView(player: player, isSelected: isSelected, scale: scale, showArms: showArms,
                         isDragging: gestureMode != .undecided, isHighlighted: isHighlighted)
            .position(screenPosition)
            .contentShape(hitShape)
            .gesture(
                interactive ?
                DragGesture(minimumDistance: 2)
                    .onChanged { value in
                        if gestureMode == .undecided {
                            let start = value.startLocation
                            if isNearArm(start) {
                                gestureMode = .rotate
                                let fingerAngle = atan2(Double(start.x - screenPosition.x), Double(screenPosition.y - start.y))
                                rotationOffset = player.facing - fingerAngle
                            } else {
                                gestureMode = .move
                                grabOffset = CGSize(width: start.x - screenPosition.x,
                                                    height: start.y - screenPosition.y)
                            }
                            Haptics.grab()
                        }

                        switch gestureMode {
                        case .move:
                            onMove?(CGPoint(x: value.location.x - grabOffset.width,
                                            y: value.location.y - grabOffset.height))
                        case .rotate:
                            let dx = Double(value.location.x - screenPosition.x)
                            let dy = Double(value.location.y - screenPosition.y)
                            onRotate?(atan2(dx, -dy) + rotationOffset)
                        case .undecided:
                            break
                        }
                    }
                    .onEnded { _ in
                        if gestureMode == .move {
                            onMoveEnd?()
                        }
                        gestureMode = .undecided
                        grabOffset = .zero
                    }
                : nil
            )
            .allowsHitTesting(interactive)
    }
}

/// Light haptic feedback used by player and ball drags.
enum Haptics {
    static func grab() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func candidate() { UISelectionFeedbackGenerator().selectionChanged() }
    static func snap() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
}

// Vision cone layer rendered on the court with proper 10m scale and gradient
struct VisionConeLayer: View {
    let players: [Player]
    let courtSize: CGSize
    let origin: CGPoint
    let isPortrait: Bool
    let courtMode: CourtMode

    private var visionRadius: CGFloat {
        let metersPerPixel: CGFloat
        if isPortrait {
            metersPerPixel = courtSize.width / 15.0
        } else if courtMode == .full {
            metersPerPixel = courtSize.height / 15.0
        } else {
            metersPerPixel = courtSize.width / 15.0
        }
        return 10.0 * metersPerPixel
    }

    private func screenPos(for player: Player) -> CGPoint {
        if isPortrait {
            return CGPoint(x: origin.x + player.position.x * courtSize.width,
                           y: origin.y + (1 - player.position.y) * courtSize.height)
        } else if courtMode == .half {
            return CGPoint(x: origin.x + player.position.x * courtSize.width,
                           y: origin.y + (1 - player.position.y) * courtSize.height)
        } else {
            return CGPoint(x: origin.x + player.position.y * courtSize.width,
                           y: origin.y + player.position.x * courtSize.height)
        }
    }

    var body: some View {
        Canvas { context, size in
            let spread: CGFloat = .pi / 3
            let segments = 30
            let rings = 20

            for player in players {
                let center = screenPos(for: player)
                let baseColor: Color = Theme.team(player.team)
                let facing = player.facing

                for r in (0..<rings).reversed() {
                    let outerR = visionRadius * CGFloat(r + 1) / CGFloat(rings)
                    let innerR = visionRadius * CGFloat(r) / CGFloat(rings)
                    let alpha = 0.18 * (1.0 - CGFloat(r) / CGFloat(rings))

                    var strip = Path()
                    for i in 0...segments {
                        let t = CGFloat(i) / CGFloat(segments)
                        let angle = facing - spread / 2 + t * spread - .pi / 2
                        let x = center.x + outerR * cos(angle)
                        let y = center.y + outerR * sin(angle)
                        if i == 0 { strip.move(to: CGPoint(x: x, y: y)) }
                        else { strip.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    for i in (0...segments).reversed() {
                        let t = CGFloat(i) / CGFloat(segments)
                        let angle = facing - spread / 2 + t * spread - .pi / 2
                        let x = center.x + innerR * cos(angle)
                        let y = center.y + innerR * sin(angle)
                        strip.addLine(to: CGPoint(x: x, y: y))
                    }
                    strip.closeSubpath()
                    context.fill(strip, with: .color(baseColor.opacity(alpha)))
                }
            }
        }
    }
}

struct BallView: View {
    let isSelected: Bool
    var scale: CGFloat = 1.0
    var isDragging: Bool = false

    private var ballSize: CGFloat { MarkerMetrics.ballRadius(scale) * 2 }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 1.0, green: 0.55, blue: 0.1), Color(red: 0.8, green: 0.35, blue: 0.0)],
                        center: .init(x: 0.35, y: 0.35),
                        startRadius: 0,
                        endRadius: ballSize * 0.64
                    )
                )
                .frame(width: ballSize, height: ballSize)

            Canvas { context, size in
                let cx = size.width / 2
                let cy = size.height / 2
                let r = size.width / 2 - 1
                let style = StrokeStyle(lineWidth: 1.0 * scale, lineCap: .round)
                let color: Color = .black.opacity(0.45)

                var vLine = Path()
                vLine.move(to: CGPoint(x: cx, y: cy - r))
                vLine.addLine(to: CGPoint(x: cx, y: cy + r))
                context.stroke(vLine, with: .color(color), style: style)

                var hLine = Path()
                hLine.move(to: CGPoint(x: cx - r, y: cy))
                hLine.addLine(to: CGPoint(x: cx + r, y: cy))
                context.stroke(hLine, with: .color(color), style: style)

                var leftCurve = Path()
                leftCurve.move(to: CGPoint(x: cx - r * 0.45, y: cy - r))
                leftCurve.addQuadCurve(
                    to: CGPoint(x: cx - r * 0.45, y: cy + r),
                    control: CGPoint(x: cx - r * 0.85, y: cy)
                )
                context.stroke(leftCurve, with: .color(color), style: style)

                var rightCurve = Path()
                rightCurve.move(to: CGPoint(x: cx + r * 0.45, y: cy - r))
                rightCurve.addQuadCurve(
                    to: CGPoint(x: cx + r * 0.45, y: cy + r),
                    control: CGPoint(x: cx + r * 0.85, y: cy)
                )
                context.stroke(rightCurve, with: .color(color), style: style)
            }
            .frame(width: ballSize, height: ballSize)

            if isSelected {
                Circle()
                    .stroke(Theme.highlight, lineWidth: 3 * scale)
                    .frame(width: ballSize + 6 * scale, height: ballSize + 6 * scale)
            }
        }
        .scaleEffect(isDragging ? 1.15 : 1.0)
        .shadow(color: .black.opacity(isDragging ? 0.35 : 0.3),
                radius: (isDragging ? 5 : 2) * scale, x: 0, y: (isDragging ? 3 : 1) * scale)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isDragging)
    }
}
