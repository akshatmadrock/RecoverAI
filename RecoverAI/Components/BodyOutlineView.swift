import SwiftUI

struct BodyOutlineView: View {
    let soreness: BodyRegionSoreness
    let side: BodySide
    var onRegionTapped: (BodyRegion) -> Void

    private var regionsForSide: [BodyRegion] {
        BodyRegion.regions(for: side)
    }

    private func color(for level: Int) -> Color {
        switch level {
        case 0: return .green.opacity(0.5)
        case 1: return .yellow.opacity(0.65)
        case 2: return .orange.opacity(0.75)
        case 3: return .red.opacity(0.85)
        default: return .green.opacity(0.5)
        }
    }

    var body: some View {
        Canvas { context, size in
            for region in regionsForSide {
                let path = bodyPath(for: region, in: size)
                let fill = color(for: soreness.value(for: region))
                context.fill(path, with: .color(fill))
                context.stroke(path, with: .color(.primary.opacity(0.2)), lineWidth: 0.8)
            }

            if side == .front {
                drawFrontMuscleLines(context: &context, size: size)
            } else {
                drawBackMuscleLines(context: &context, size: size)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
        .contentShape(Rectangle())
        .gesture(
            SpatialTapGesture()
                .onEnded { value in
                    let size = CGSize(width: 280, height: 500)
                    for region in regionsForSide.reversed() {
                        let path = bodyPath(for: region, in: size)
                        if path.contains(value.location) {
                            onRegionTapped(region)
                            return
                        }
                    }
                }
        )
    }

    private var accessibilityDescription: String {
        let descriptions = regionsForSide.compactMap { region -> String? in
            let level = soreness.value(for: region)
            let severity: String
            switch level {
            case 0: severity = "none"
            case 1: severity = "mild"
            case 2: severity = "moderate"
            case 3: severity = "severe"
            default: severity = "none"
            }
            return "\(region.displayName), severity \(severity)"
        }
        return "Body map \(side.rawValue) view. " + descriptions.joined(separator: ". ")
    }

    // MARK: - Front muscle lines

    private func drawFrontMuscleLines(context: inout GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        let lineColor = Color.primary.opacity(0.08)
        let lineWidth: CGFloat = 0.6

        // Pec split
        var pecLine = Path()
        pecLine.move(to: CGPoint(x: w * 0.5, y: h * 0.175))
        pecLine.addLine(to: CGPoint(x: w * 0.5, y: h * 0.26))
        context.stroke(pecLine, with: .color(lineColor), lineWidth: lineWidth)

        // Ab lines (horizontal)
        for yFrac in [0.295, 0.325, 0.355] {
            var abLine = Path()
            abLine.move(to: CGPoint(x: w * 0.42, y: h * yFrac))
            abLine.addLine(to: CGPoint(x: w * 0.58, y: h * yFrac))
            context.stroke(abLine, with: .color(lineColor), lineWidth: lineWidth)
        }
        // Ab center line
        var abCenter = Path()
        abCenter.move(to: CGPoint(x: w * 0.5, y: h * 0.265))
        abCenter.addLine(to: CGPoint(x: w * 0.5, y: h * 0.39))
        context.stroke(abCenter, with: .color(lineColor), lineWidth: lineWidth)

        // Quad split lines
        for xFrac in [0.42, 0.58] {
            var quadLine = Path()
            quadLine.move(to: CGPoint(x: w * xFrac, y: h * 0.47))
            quadLine.addLine(to: CGPoint(x: w * xFrac, y: h * 0.62))
            context.stroke(quadLine, with: .color(lineColor), lineWidth: lineWidth)
        }
    }

    // MARK: - Back muscle lines

    private func drawBackMuscleLines(context: inout GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        let lineColor = Color.primary.opacity(0.08)
        let lineWidth: CGFloat = 0.6

        // Spine line
        var spine = Path()
        spine.move(to: CGPoint(x: w * 0.5, y: h * 0.14))
        spine.addLine(to: CGPoint(x: w * 0.5, y: h * 0.42))
        context.stroke(spine, with: .color(lineColor), lineWidth: lineWidth)

        // Left scapula outline
        var leftScap = Path()
        leftScap.move(to: CGPoint(x: w * 0.38, y: h * 0.18))
        leftScap.addCurve(
            to: CGPoint(x: w * 0.38, y: h * 0.26),
            control1: CGPoint(x: w * 0.34, y: h * 0.20),
            control2: CGPoint(x: w * 0.34, y: h * 0.24)
        )
        context.stroke(leftScap, with: .color(lineColor), lineWidth: lineWidth)

        // Right scapula outline
        var rightScap = Path()
        rightScap.move(to: CGPoint(x: w * 0.62, y: h * 0.18))
        rightScap.addCurve(
            to: CGPoint(x: w * 0.62, y: h * 0.26),
            control1: CGPoint(x: w * 0.66, y: h * 0.20),
            control2: CGPoint(x: w * 0.66, y: h * 0.24)
        )
        context.stroke(rightScap, with: .color(lineColor), lineWidth: lineWidth)

        // Hamstring split lines
        for xFrac in [0.41, 0.59] {
            var hamLine = Path()
            hamLine.move(to: CGPoint(x: w * xFrac, y: h * 0.46))
            hamLine.addLine(to: CGPoint(x: w * xFrac, y: h * 0.61))
            context.stroke(hamLine, with: .color(lineColor), lineWidth: lineWidth)
        }
    }

    // MARK: - Body region paths

    private func bodyPath(for region: BodyRegion, in size: CGSize) -> Path {
        let w = size.width
        let h = size.height

        switch region {
        case .head:
            return headPath(w: w, h: h)
        case .shoulders:
            return shouldersPath(w: w, h: h)
        case .chest:
            return chestPath(w: w, h: h)
        case .upperBack:
            return upperBackPath(w: w, h: h)
        case .core:
            return corePath(w: w, h: h)
        case .lowerBack:
            return lowerBackPath(w: w, h: h)
        case .leftArm:
            return armPath(w: w, h: h, left: true)
        case .rightArm:
            return armPath(w: w, h: h, left: false)
        case .hips:
            return hipsPath(w: w, h: h)
        case .leftQuad:
            return quadPath(w: w, h: h, left: true)
        case .rightQuad:
            return quadPath(w: w, h: h, left: false)
        case .leftHamstring:
            return hamstringPath(w: w, h: h, left: true)
        case .rightHamstring:
            return hamstringPath(w: w, h: h, left: false)
        case .leftCalf:
            return calfPath(w: w, h: h, left: true)
        case .rightCalf:
            return calfPath(w: w, h: h, left: false)
        case .leftFoot:
            return footPath(w: w, h: h, left: true)
        case .rightFoot:
            return footPath(w: w, h: h, left: false)
        }
    }

    private func headPath(w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        let cx = w * 0.5
        let cy = h * 0.055
        let rx = w * 0.075
        let ry = h * 0.048
        path.addEllipse(in: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        let nw = w * 0.05
        path.addRoundedRect(in: CGRect(x: cx - nw, y: h * 0.098, width: nw * 2, height: h * 0.04), cornerSize: CGSize(width: 4, height: 4))
        return path
    }

    private func shouldersPath(w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: w * 0.28, y: h * 0.13, width: w * 0.1, height: h * 0.06))
        path.addEllipse(in: CGRect(x: w * 0.62, y: h * 0.13, width: w * 0.1, height: h * 0.06))
        path.addRoundedRect(in: CGRect(x: w * 0.36, y: h * 0.135, width: w * 0.28, height: h * 0.035), cornerSize: CGSize(width: 8, height: 8))
        return path
    }

    private func chestPath(w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: w * 0.36, y: h * 0.17))
        path.addCurve(to: CGPoint(x: w * 0.36, y: h * 0.26), control1: CGPoint(x: w * 0.28, y: h * 0.19), control2: CGPoint(x: w * 0.30, y: h * 0.25))
        path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.26))
        path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.17))
        path.closeSubpath()
        path.move(to: CGPoint(x: w * 0.64, y: h * 0.17))
        path.addCurve(to: CGPoint(x: w * 0.64, y: h * 0.26), control1: CGPoint(x: w * 0.72, y: h * 0.19), control2: CGPoint(x: w * 0.70, y: h * 0.25))
        path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.26))
        path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.17))
        path.closeSubpath()
        return path
    }

    private func upperBackPath(w: CGFloat, h: CGFloat) -> Path {
        // Full upper back for back view - trapezius and rhomboids area
        var path = Path()
        path.move(to: CGPoint(x: w * 0.36, y: h * 0.17))
        path.addCurve(to: CGPoint(x: w * 0.34, y: h * 0.27), control1: CGPoint(x: w * 0.30, y: h * 0.19), control2: CGPoint(x: w * 0.30, y: h * 0.25))
        path.addLine(to: CGPoint(x: w * 0.66, y: h * 0.27))
        path.addCurve(to: CGPoint(x: w * 0.64, y: h * 0.17), control1: CGPoint(x: w * 0.70, y: h * 0.25), control2: CGPoint(x: w * 0.70, y: h * 0.19))
        path.closeSubpath()
        return path
    }

    private func corePath(w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: w * 0.40, y: h * 0.265))
        path.addLine(to: CGPoint(x: w * 0.60, y: h * 0.265))
        path.addLine(to: CGPoint(x: w * 0.57, y: h * 0.39))
        path.addLine(to: CGPoint(x: w * 0.43, y: h * 0.39))
        path.closeSubpath()
        return path
    }

    private func lowerBackPath(w: CGFloat, h: CGFloat) -> Path {
        // Full lower back - lumbar area
        var path = Path()
        path.move(to: CGPoint(x: w * 0.36, y: h * 0.27))
        path.addLine(to: CGPoint(x: w * 0.64, y: h * 0.27))
        path.addLine(to: CGPoint(x: w * 0.60, y: h * 0.40))
        path.addLine(to: CGPoint(x: w * 0.40, y: h * 0.40))
        path.closeSubpath()
        return path
    }

    private func armPath(w: CGFloat, h: CGFloat, left: Bool) -> Path {
        var path = Path()
        let sign: CGFloat = left ? -1 : 1
        let cx = w * 0.5 + sign * w * 0.24
        let uaTop = h * 0.17
        let uaBot = h * 0.30
        let uaW = w * 0.055

        path.move(to: CGPoint(x: cx - uaW, y: uaTop))
        path.addCurve(to: CGPoint(x: cx - uaW * 0.8, y: uaBot), control1: CGPoint(x: cx - uaW * 1.4, y: h * 0.22), control2: CGPoint(x: cx - uaW * 1.1, y: h * 0.27))
        path.addLine(to: CGPoint(x: cx + uaW * 0.8, y: uaBot))
        path.addCurve(to: CGPoint(x: cx + uaW, y: uaTop), control1: CGPoint(x: cx + uaW * 1.1, y: h * 0.27), control2: CGPoint(x: cx + uaW * 1.4, y: h * 0.22))
        path.closeSubpath()

        let faTop = h * 0.305
        let faBot = h * 0.42
        let faW = w * 0.04

        path.move(to: CGPoint(x: cx - faW, y: faTop))
        path.addCurve(to: CGPoint(x: cx - faW * 0.6, y: faBot), control1: CGPoint(x: cx - faW * 1.2, y: h * 0.35), control2: CGPoint(x: cx - faW * 0.8, y: h * 0.40))
        path.addLine(to: CGPoint(x: cx + faW * 0.6, y: faBot))
        path.addCurve(to: CGPoint(x: cx + faW, y: faTop), control1: CGPoint(x: cx + faW * 0.8, y: h * 0.40), control2: CGPoint(x: cx + faW * 1.2, y: h * 0.35))
        path.closeSubpath()

        return path
    }

    private func hipsPath(w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: w * 0.35, y: h * 0.39))
        path.addCurve(to: CGPoint(x: w * 0.35, y: h * 0.44), control1: CGPoint(x: w * 0.30, y: h * 0.40), control2: CGPoint(x: w * 0.30, y: h * 0.43))
        path.addLine(to: CGPoint(x: w * 0.65, y: h * 0.44))
        path.addCurve(to: CGPoint(x: w * 0.65, y: h * 0.39), control1: CGPoint(x: w * 0.70, y: h * 0.43), control2: CGPoint(x: w * 0.70, y: h * 0.40))
        path.closeSubpath()
        return path
    }

    private func quadPath(w: CGFloat, h: CGFloat, left: Bool) -> Path {
        var path = Path()
        let cx = left ? w * 0.41 : w * 0.59
        let qw = w * 0.075

        path.move(to: CGPoint(x: cx - qw, y: h * 0.445))
        path.addCurve(to: CGPoint(x: cx - qw * 0.7, y: h * 0.62), control1: CGPoint(x: cx - qw * 1.3, y: h * 0.49), control2: CGPoint(x: cx - qw * 1.0, y: h * 0.58))
        path.addCurve(to: CGPoint(x: cx + qw * 0.7, y: h * 0.62), control1: CGPoint(x: cx - qw * 0.3, y: h * 0.635), control2: CGPoint(x: cx + qw * 0.3, y: h * 0.635))
        path.addCurve(to: CGPoint(x: cx + qw, y: h * 0.445), control1: CGPoint(x: cx + qw * 1.0, y: h * 0.58), control2: CGPoint(x: cx + qw * 1.3, y: h * 0.49))
        path.closeSubpath()
        return path
    }

    private func hamstringPath(w: CGFloat, h: CGFloat, left: Bool) -> Path {
        var path = Path()
        let cx = left ? w * 0.41 : w * 0.59
        let hw = w * 0.07

        // Full hamstring for back view
        path.move(to: CGPoint(x: cx - hw, y: h * 0.445))
        path.addCurve(to: CGPoint(x: cx - hw * 0.7, y: h * 0.62), control1: CGPoint(x: cx - hw * 1.2, y: h * 0.49), control2: CGPoint(x: cx - hw * 0.9, y: h * 0.58))
        path.addCurve(to: CGPoint(x: cx + hw * 0.7, y: h * 0.62), control1: CGPoint(x: cx - hw * 0.3, y: h * 0.635), control2: CGPoint(x: cx + hw * 0.3, y: h * 0.635))
        path.addCurve(to: CGPoint(x: cx + hw, y: h * 0.445), control1: CGPoint(x: cx + hw * 0.9, y: h * 0.58), control2: CGPoint(x: cx + hw * 1.2, y: h * 0.49))
        path.closeSubpath()
        return path
    }

    private func calfPath(w: CGFloat, h: CGFloat, left: Bool) -> Path {
        var path = Path()
        let cx = left ? w * 0.41 : w * 0.59
        let cw = w * 0.05

        path.move(to: CGPoint(x: cx, y: h * 0.635))
        path.addCurve(to: CGPoint(x: cx - cw, y: h * 0.72), control1: CGPoint(x: cx - cw * 1.2, y: h * 0.66), control2: CGPoint(x: cx - cw * 1.3, y: h * 0.70))
        path.addCurve(to: CGPoint(x: cx - cw * 0.5, y: h * 0.83), control1: CGPoint(x: cx - cw * 0.8, y: h * 0.76), control2: CGPoint(x: cx - cw * 0.6, y: h * 0.80))
        path.addLine(to: CGPoint(x: cx + cw * 0.5, y: h * 0.83))
        path.addCurve(to: CGPoint(x: cx + cw, y: h * 0.72), control1: CGPoint(x: cx + cw * 0.6, y: h * 0.80), control2: CGPoint(x: cx + cw * 0.8, y: h * 0.76))
        path.addCurve(to: CGPoint(x: cx, y: h * 0.635), control1: CGPoint(x: cx + cw * 1.3, y: h * 0.70), control2: CGPoint(x: cx + cw * 1.2, y: h * 0.66))
        path.closeSubpath()
        return path
    }

    private func footPath(w: CGFloat, h: CGFloat, left: Bool) -> Path {
        var path = Path()
        let cx = left ? w * 0.41 : w * 0.59
        let fw = w * 0.05
        let fh = h * 0.03

        path.move(to: CGPoint(x: cx - fw * 0.6, y: h * 0.835))
        path.addLine(to: CGPoint(x: cx - fw * 0.8, y: h * 0.835 + fh))
        path.addCurve(to: CGPoint(x: cx + fw * 0.8, y: h * 0.835 + fh), control1: CGPoint(x: cx - fw * 0.5, y: h * 0.835 + fh * 1.4), control2: CGPoint(x: cx + fw * 0.5, y: h * 0.835 + fh * 1.4))
        path.addLine(to: CGPoint(x: cx + fw * 0.6, y: h * 0.835))
        path.closeSubpath()
        return path
    }
}
