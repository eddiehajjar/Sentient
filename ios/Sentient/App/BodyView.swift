import SwiftUI

struct BodyView: View {
    let personId: String
    let date: Date
    let insights: [Organ: Insight]
    let selectedOrgan: Organ?
    let bpmInput: Double?
    let selectedLayer: SystemLayer
    let onOrganSelected: (Organ) -> Void
    
    // Use bpmInput if provided, otherwise fallback to default
    private var currentBPM: Double {
        bpmInput ?? 60.0
    }
    
    @State private var animationPhase: Double = 0
    @State private var pulseScale: CGFloat = 1.0
    
    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack {
            // Header
            VStack(spacing: 4) {
                Text("Health Overview")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("\(personId) • \(date, style: .date)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.bottom)
            
            // Body Visualization
            ZStack {
                // Background silhouette
                bodySilhouette
                
                // Circulation animation
                circulationLines
                
                // Organ overlays
                organOverlays
            }
            .frame(width: 300, height: 400)
            .scaleEffect(pulseScale)
            .animation(.easeInOut(duration: 0.5), value: pulseScale)
            
            // Organ status indicators
            organStatusIndicators
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
        .onReceive(timer) { _ in
            updateAnimation()
        }
    }
    
    // MARK: - Body Silhouette
    
    private var bodySilhouette: some View {
        Path { path in
            // Head
            path.addEllipse(in: CGRect(x: 125, y: 20, width: 50, height: 50))
            
            // Neck
            path.move(to: CGPoint(x: 140, y: 70))
            path.addLine(to: CGPoint(x: 160, y: 70))
            
            // Torso
            path.move(to: CGPoint(x: 120, y: 70))
            path.addCurve(
                to: CGPoint(x: 120, y: 200),
                control1: CGPoint(x: 100, y: 100),
                control2: CGPoint(x: 100, y: 150)
            )
            path.addLine(to: CGPoint(x: 180, y: 200))
            path.addCurve(
                to: CGPoint(x: 180, y: 70),
                control1: CGPoint(x: 200, y: 150),
                control2: CGPoint(x: 200, y: 100)
            )
            path.closeSubpath()
            
            // Arms
            path.move(to: CGPoint(x: 120, y: 90))
            path.addCurve(
                to: CGPoint(x: 80, y: 140),
                control1: CGPoint(x: 100, y: 100),
                control2: CGPoint(x: 80, y: 120)
            )
            
            path.move(to: CGPoint(x: 180, y: 90))
            path.addCurve(
                to: CGPoint(x: 220, y: 140),
                control1: CGPoint(x: 200, y: 100),
                control2: CGPoint(x: 220, y: 120)
            )
            
            // Legs
            path.move(to: CGPoint(x: 130, y: 200))
            path.addLine(to: CGPoint(x: 120, y: 280))
            
            path.move(to: CGPoint(x: 170, y: 200))
            path.addLine(to: CGPoint(x: 180, y: 280))
        }
        .stroke(Color.primary.opacity(0.3), lineWidth: 2)
        .fill(Color.primary.opacity(0.1))
    }
    
    // MARK: - Circulation Lines
    
    private var circulationLines: some View {
        ZStack {
            // Arterial lines
            ForEach(0..<3, id: \.self) { index in
                Path { path in
                    let yOffset = 80 + Double(index) * 30
                    path.move(to: CGPoint(x: 150, y: yOffset))
                    path.addLine(to: CGPoint(x: 150 + 20 * sin(animationPhase + Double(index)), y: yOffset))
                }
                .stroke(
                    Color.red.opacity(0.6),
                    style: StrokeStyle(
                        lineWidth: 2,
                        lineCap: .round,
                        dash: [5, 5]
                    )
                )
            }
        }
    }
    
    // MARK: - Organ Overlays
    
    private var organOverlays: some View {
        ZStack {
            // Brain
            if selectedLayer.organs.contains(.brain) {
                organCircle(
                    center: CGPoint(x: 150, y: 45),
                    radius: 15,
                    organ: .brain
                )
            }
            
            // Heart
            if selectedLayer.organs.contains(.heart) {
                organHeart(
                    center: CGPoint(x: 150, y: 120),
                    organ: .heart
                )
            }
            
            // Gut
            if selectedLayer.organs.contains(.gut) {
                organEllipse(
                    center: CGPoint(x: 150, y: 160),
                    width: 40,
                    height: 20,
                    organ: .gut
                )
            }
            
            // Muscle (represented as arms)
            if selectedLayer.organs.contains(.muscle) {
                organMuscle
            }
        }
    }
    
    private func organCircle(center: CGPoint, radius: CGFloat, organ: Organ) -> some View {
        let insight = insights[organ]
        let band = insight?.band ?? .amber
        let isSelected = selectedOrgan == organ
        let shouldPulse = band == .amber || band == .red
        
        return Circle()
            .fill(organColor(for: band))
            .frame(width: radius * 2, height: radius * 2)
            .position(center)
            .overlay(
                Circle()
                    .stroke(Color.white, lineWidth: isSelected ? 3 : 1)
                    .frame(width: radius * 2, height: radius * 2)
            )
            .scaleEffect(shouldPulse ? pulseScale : 1.0)
            .onTapGesture {
                onOrganSelected(organ)
            }
            .accessibilityLabel("\(organ.displayName) - \(band.displayName)")
    }
    
    private func organHeart(center: CGPoint, organ: Organ) -> some View {
        let insight = insights[organ]
        let band = insight?.band ?? .amber
        let isSelected = selectedOrgan == organ
        let shouldPulse = band == .amber || band == .red
        
        return Path { path in
            // Simple heart shape
            path.move(to: CGPoint(x: center.x, y: center.y - 8))
            path.addCurve(
                to: CGPoint(x: center.x - 8, y: center.y + 4),
                control1: CGPoint(x: center.x - 4, y: center.y - 4),
                control2: CGPoint(x: center.x - 8, y: center.y)
            )
            path.addCurve(
                to: CGPoint(x: center.x, y: center.y + 8),
                control1: CGPoint(x: center.x - 8, y: center.y + 8),
                control2: CGPoint(x: center.x - 4, y: center.y + 8)
            )
            path.addCurve(
                to: CGPoint(x: center.x + 8, y: center.y + 4),
                control1: CGPoint(x: center.x + 4, y: center.y + 8),
                control2: CGPoint(x: center.x + 8, y: center.y + 8)
            )
            path.addCurve(
                to: CGPoint(x: center.x, y: center.y - 8),
                control1: CGPoint(x: center.x + 8, y: center.y),
                control2: CGPoint(x: center.x + 4, y: center.y - 4)
            )
        }
        .fill(organColor(for: band))
        .overlay(
            Path { path in
                path.move(to: CGPoint(x: center.x, y: center.y - 8))
                path.addCurve(
                    to: CGPoint(x: center.x - 8, y: center.y + 4),
                    control1: CGPoint(x: center.x - 4, y: center.y - 4),
                    control2: CGPoint(x: center.x - 8, y: center.y)
                )
                path.addCurve(
                    to: CGPoint(x: center.x, y: center.y + 8),
                    control1: CGPoint(x: center.x - 8, y: center.y + 8),
                    control2: CGPoint(x: center.x - 4, y: center.y + 8)
                )
                path.addCurve(
                    to: CGPoint(x: center.x + 8, y: center.y + 4),
                    control1: CGPoint(x: center.x + 4, y: center.y + 8),
                    control2: CGPoint(x: center.x + 8, y: center.y + 8)
                )
                path.addCurve(
                    to: CGPoint(x: center.x, y: center.y - 8),
                    control1: CGPoint(x: center.x + 8, y: center.y),
                    control2: CGPoint(x: center.x + 4, y: center.y - 4)
                )
            }
            .stroke(Color.white, lineWidth: isSelected ? 3 : 1)
        )
        .scaleEffect(shouldPulse ? pulseScale : 1.0)
        .onTapGesture {
            onOrganSelected(organ)
        }
        .accessibilityLabel("\(organ.displayName) - \(band.displayName)")
    }
    
    private func organEllipse(center: CGPoint, width: CGFloat, height: CGFloat, organ: Organ) -> some View {
        let insight = insights[organ]
        let band = insight?.band ?? .amber
        let isSelected = selectedOrgan == organ
        let shouldPulse = band == .amber || band == .red
        
        return Ellipse()
            .fill(organColor(for: band))
            .frame(width: width, height: height)
            .position(center)
            .overlay(
                Ellipse()
                    .stroke(Color.white, lineWidth: isSelected ? 3 : 1)
                    .frame(width: width, height: height)
            )
            .scaleEffect(shouldPulse ? pulseScale : 1.0)
            .onTapGesture {
                onOrganSelected(organ)
            }
            .accessibilityLabel("\(organ.displayName) - \(band.displayName)")
    }
    
    private var organMuscle: some View {
        let insight = insights[.muscle]
        let band = insight?.band ?? .amber
        let isSelected = selectedOrgan == .muscle
        let shouldPulse = band == .amber || band == .red
        
        return ZStack {
            // Left arm
            Path { path in
                path.move(to: CGPoint(x: 120, y: 90))
                path.addCurve(
                    to: CGPoint(x: 80, y: 140),
                    control1: CGPoint(x: 100, y: 100),
                    control2: CGPoint(x: 80, y: 120)
                )
            }
            .stroke(organColor(for: band), lineWidth: 4)
            .scaleEffect(shouldPulse ? pulseScale : 1.0)
            
            // Right arm
            Path { path in
                path.move(to: CGPoint(x: 180, y: 90))
                path.addCurve(
                    to: CGPoint(x: 220, y: 140),
                    control1: CGPoint(x: 200, y: 100),
                    control2: CGPoint(x: 220, y: 120)
                )
            }
            .stroke(organColor(for: band), lineWidth: 4)
            .scaleEffect(shouldPulse ? pulseScale : 1.0)
        }
        .onTapGesture {
            onOrganSelected(.muscle)
        }
        .accessibilityLabel("\(Organ.muscle.displayName) - \(band.displayName)")
    }
    
    // MARK: - Organ Status Indicators
    
    private var organStatusIndicators: some View {
        HStack(spacing: 20) {
            ForEach(selectedLayer.organs, id: \.self) { organ in
                VStack(spacing: 4) {
                    Circle()
                        .fill(organColor(for: insights[organ]?.band ?? .amber))
                        .frame(width: 12, height: 12)
                    
                    Text(organ.displayName)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.top)
    }
    
    // MARK: - Helper Methods
    
    private func organColor(for band: Band?) -> Color {
        switch band {
        case .green:
            return .green
        case .amber:
            return .orange
        case .red:
            return .red
        case .none:
            return .gray
        }
    }
    
    private func updateAnimation() {
        // Update circulation animation based on BPM
        let bpmMultiplier = currentBPM > 0 ? currentBPM / 60.0 : 1.0
        animationPhase += 0.1 * bpmMultiplier
        
        // Update pulse animation for stressed organs
        let hasStressedOrgans = insights.values.contains { insight in
            insight.band == .amber || insight.band == .red
        }
        
        if hasStressedOrgans {
            pulseScale = 1.0 + 0.1 * sin(animationPhase * 2)
        } else {
            pulseScale = 1.0
        }
    }
}
