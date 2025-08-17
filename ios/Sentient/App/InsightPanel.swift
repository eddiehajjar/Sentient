import SwiftUI

struct InsightPanel: View {
    let insight: Insight
    let onExportPDF: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(insight.organ.displayName)
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Health Score")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Band pill
                bandPill
            }
            
            // Score Section
            VStack(spacing: 8) {
                Text(scoreText)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(scoreColor)
                
                Text("out of 100")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical)
            
            // Action Section
            VStack(alignment: .leading, spacing: 8) {
                Text("Recommended Action")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(insight.action)
                    .font(.body)
                    .foregroundColor(.primary)
            }
            
            // Drivers Section
            VStack(alignment: .leading, spacing: 8) {
                Text("Key Drivers")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(insight.drivers.prefix(4), id: \.self) { driver in
                        Text(driver)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(.tertiarySystemBackground))
                            .cornerRadius(6)
                    }
                }
            }
            
            // Why Section
            VStack(alignment: .leading, spacing: 8) {
                Text("Why This Matters")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(insight.why)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .lineLimit(nil)
            }
            
            Spacer()
            
            // Export Button
            Button(action: onExportPDF) {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text("Export PDF Report")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    private var bandPill: some View {
        Text(insight.band?.displayName.uppercased() ?? "UNKNOWN")
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(bandBackgroundColor)
            )
            .foregroundColor(bandTextColor)
    }
    
    private var scoreText: String {
        if let score = insight.score {
            return "\(Int(score))"
        } else {
            return "—"
        }
    }
    
    private var scoreColor: Color {
        guard let band = insight.band else { return .secondary }
        
        switch band {
        case .green:
            return .green
        case .amber:
            return .orange
        case .red:
            return .red
        }
    }
    
    private var bandBackgroundColor: Color {
        guard let band = insight.band else { return .gray }
        
        switch band {
        case .green:
            return .green.opacity(0.2)
        case .amber:
            return .orange.opacity(0.2)
        case .red:
            return .red.opacity(0.2)
        }
    }
    
    private var bandTextColor: Color {
        guard let band = insight.band else { return .secondary }
        
        switch band {
        case .green:
            return .green
        case .amber:
            return .orange
        case .red:
            return .red
        }
    }
}
