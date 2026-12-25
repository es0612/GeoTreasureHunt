import SwiftUI
import GeoSonarCore
import CoreLocation

/// A view that displays a treasure map in a list row format
@available(iOS 15.0, macOS 12.0, *)
public struct MapRowView: View {
    // MARK: - Properties
    
    private let treasureMap: TreasureMap
    private let action: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    // MARK: - Initialization
    
    public init(treasureMap: TreasureMap, action: @escaping () -> Void) {
        self.treasureMap = treasureMap
        self.action = action
    }
    
    // MARK: - Body
    
    public var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Map icon
                // 大きな文字（AX1〜AX5）では絵が 40pt の枠からはみ出して青い四角に見えたので、出さない（#12）
                if !isLargeText {
                    Image(systemName: "map.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                        .frame(width: 40, height: 40)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .accessibilityHidden(true)
                }
                
                // Map details
                VStack(alignment: .leading, spacing: 4) {
                    Text(treasureMap.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(isLargeText ? 3 : 1)
                    
                    // 説明文は標準の文字でも 2 行で「…」と切れていたので、行数で切らない（#12）
                    Text(treasureMap.description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    // 大きな文字（AX1〜AX5）では横に並ばず数字が欠けたので、縦に積む（#12）
                    statsLayout {
                        // Difficulty badge
                        HStack(spacing: 4) {
                            Image(systemName: difficultyIcon)
                                .font(.caption)
                            Text(treasureMap.difficulty.localizedDescription)
                                .font(.caption)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(difficultyColor.opacity(0.2))
                        .foregroundColor(difficultyColor)
                        .clipShape(Capsule())
                        .fixedSize()
                        
                        if !isLargeText {
                            Spacer()
                        }
                        
                        // Treasure count
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundColor(.orange)
                            Text("\(treasureMap.treasures.count)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .fixedSize()
                        
                        // Total points
                        HStack(spacing: 4) {
                            Image(systemName: "trophy.fill")
                                .font(.caption)
                                .foregroundColor(.yellow)
                            Text("\(treasureMap.totalPoints)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .fixedSize()
                    }
                }
                
                Spacer()
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("ダブルタップで、この地図で宝探しを始めます")
        .accessibilityAddTraits(.isButton)
    }
    
    // MARK: - Private Computed Properties
    
    private var isLargeText: Bool {
        dynamicTypeSize.isAccessibilitySize
    }
    
    private var statsLayout: AnyLayout {
        isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
    }
    
    private var difficultyIcon: String {
        switch treasureMap.difficulty {
        case .easy:
            return "leaf.fill"
        case .medium:
            return "flame.fill"
        case .hard:
            return "bolt.fill"
        }
    }
    
    private var difficultyColor: Color {
        switch treasureMap.difficulty {
        case .easy:
            return .green
        case .medium:
            return .orange
        case .hard:
            return .red
        }
    }
    
    private var accessibilityLabel: String {
        return "\(treasureMap.name)、\(treasureMap.description)、むずかしさ \(treasureMap.difficulty.localizedDescription)、宝 \(treasureMap.treasures.count) こ、合計 \(treasureMap.totalPoints) ポイント"
    }
}

