import SwiftUI
import GeoSonarCore

/// A view that displays a compass-like interface for dowsing mode navigation
@available(iOS 15.0, macOS 12.0, *)
public struct DowsingCompassView: View {
    // MARK: - Properties
    
    /// 宝のある方角（北から時計回りの度）
    private let direction: Double
    /// 端末が向いている方角。nil なら北を上にしたまま描く（#6）
    private let heading: Double?
    
    // MARK: - Initialization
    
    public init(direction: Double, heading: Double? = nil) {
        self.direction = direction
        self.heading = heading
    }
    
    /// 針の回し方。端末の向きを引くと、針が画面の上（端末の正面）から見た宝の向きを指す
    nonisolated static func needleRotation(direction: Double, heading: Double?) -> Double {
        normalize(direction - (heading ?? 0))
    }
    
    /// 文字盤（N・E・S・W）の回し方。N が本当の北を指すように、端末の向きの分だけ逆に回す
    nonisolated static func dialRotation(heading: Double?) -> Double {
        normalize(-(heading ?? 0))
    }
    
    nonisolated static func normalize(_ degrees: Double) -> Double {
        var normalized = degrees.truncatingRemainder(dividingBy: 360)
        if normalized < 0 {
            normalized += 360
        }
        return normalized
    }
    
    // MARK: - Body
    
    // 方角の札は文字盤の下に置く。文字盤の中で下へずらしていたときは、
    // 下の「最寄りの宝まで」の札に重なっていた（#6）
    public var body: some View {
        VStack(spacing: 8) {
            compass
            directionLabel
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("ダウジングコンパス")
        .accessibilityValue("宝は\(directionDescription)の方角")
        .accessibilityHint("針はいちばん近い宝の方を指します")
    }
    
    private var compass: some View {
        ZStack {
            // 地図の上で、針が地図の場所を指しているように見えないよう、計器として背景を付ける（#10）
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 216, height: 216)
            dial
            needle
            
            // Center dot
            Circle()
                .fill(Color.primary)
                .frame(width: 6, height: 6)
        }
        .frame(width: 220, height: 220)
    }
    
    private var dial: some View {
        ZStack {
            // Outer compass ring
            Circle()
                .stroke(Color.gray.opacity(0.6), lineWidth: 2)
                .frame(width: 200, height: 200)
            
            // Compass rose background
            Circle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: 180, height: 180)
            
            // Cardinal direction markers
            ForEach(0..<4) { index in
                Rectangle()
                    .fill(Color.gray.opacity(0.7))
                    .frame(width: 2, height: 20)
                    .offset(y: -80)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
            
            // Cardinal direction labels
            ForEach(Array(cardinalDirections.enumerated()), id: \.offset) { index, label in
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                    .offset(y: -65)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
        }
        .rotationEffect(.degrees(dialRotation))
        .animation(.easeInOut(duration: 0.5), value: dialRotation)
    }
    
    private var needle: some View {
        // Direction needle
        ZStack {
            // Needle shaft
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.red)
                .frame(width: 4, height: 60)
                .offset(y: -20)
            
            // Needle point
            Triangle()
                .fill(Color.red)
                .frame(width: 12, height: 16)
                .offset(y: -58)
            
            // Needle base
            Circle()
                .fill(Color.red)
                .frame(width: 8, height: 8)
        }
        .rotationEffect(.degrees(needleRotation))
        .animation(.easeInOut(duration: 0.5), value: needleRotation)
    }
    
    private var directionLabel: some View {
        Text("宝は \(directionDescription)")
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    // 白で塗ると、暗い表示では文字も白くなって読めなかった（#12）
                    .fill(.regularMaterial)
                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
            )
    }
    
    // MARK: - Private Computed Properties
    
    private var normalizedDirection: Double {
        Self.normalize(direction)
    }
    
    private var needleRotation: Double {
        Self.needleRotation(direction: direction, heading: heading)
    }
    
    private var dialRotation: Double {
        Self.dialRotation(heading: heading)
    }
    
    private var cardinalDirections: [String] {
        return ["北", "東", "南", "西"]
    }
    
    private var directionDescription: String {
        let normalizedDir = normalizedDirection
        
        switch normalizedDir {
        case 0..<22.5, 337.5..<360:
            return "北"
        case 22.5..<67.5:
            return "北東"
        case 67.5..<112.5:
            return "東"
        case 112.5..<157.5:
            return "南東"
        case 157.5..<202.5:
            return "南"
        case 202.5..<247.5:
            return "南西"
        case 247.5..<292.5:
            return "西"
        case 292.5..<337.5:
            return "北西"
        default:
            return "北"
        }
    }
    
}

// MARK: - Triangle Shape

@available(iOS 15.0, macOS 12.0, *)
private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        
        return path
    }
}

