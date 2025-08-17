import SwiftUI

struct PlaybackView: View {
    let entries: [TimelineEntry]
    let selectedDate: Date
    let onDateSelected: (Date) -> Void
    
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging = false
    
    private let hourWidth: CGFloat = 20
    private let totalWidth: CGFloat = 24 * 20 // 24 hours * 20 points each
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("24-Hour Timeline")
                .font(.headline)
                .fontWeight(.semibold)
            
            ZStack {
                // Timeline background
                Rectangle()
                    .fill(Color(.tertiarySystemBackground))
                    .frame(height: 60)
                    .cornerRadius(8)
                
                // Hour markers
                HStack(spacing: 0) {
                    ForEach(0..<24, id: \.self) { hour in
                        Rectangle()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(width: 1, height: 20)
                            .padding(.leading, hourWidth - 1)
                    }
                }
                
                // Timeline bars
                HStack(spacing: 0) {
                    ForEach(entries, id: \.timestamp) { entry in
                        timelineBar(for: entry)
                    }
                }
                
                // Playhead
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: 2, height: 60)
                    .offset(x: playheadOffset)
                    .animation(.easeInOut(duration: 0.2), value: playheadOffset)
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        isDragging = true
                        dragOffset = value.translation.x
                    }
                    .onEnded { value in
                        isDragging = false
                        let newOffset = playheadOffset + value.translation.x
                        let clampedOffset = max(0, min(totalWidth, newOffset))
                        let hourIndex = Int(clampedOffset / hourWidth)
                        
                        if hourIndex < entries.count {
                            onDateSelected(entries[hourIndex].timestamp)
                        }
                    }
            )
            .onTapGesture { location in
                let tapOffset = location.x - totalWidth / 2
                let hourIndex = Int(tapOffset / hourWidth)
                
                if hourIndex >= 0 && hourIndex < entries.count {
                    onDateSelected(entries[hourIndex].timestamp)
                }
            }
            
            // Time labels
            HStack {
                Text("00:00")
                Spacer()
                Text("12:00")
                Spacer()
                Text("23:59")
            }
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private func timelineBar(for entry: TimelineEntry) -> some View {
        let worstBand = findWorstBand(in: entry.organs)
        
        return Rectangle()
            .fill(bandColor(for: worstBand))
            .frame(width: hourWidth, height: 40)
            .overlay(
                Rectangle()
                    .stroke(Color.primary.opacity(0.2), lineWidth: 0.5)
            )
    }
    
    private var playheadOffset: CGFloat {
        let selectedIndex = entries.firstIndex { entry in
            Calendar.current.isDate(entry.timestamp, inSameDayAs: selectedDate)
        } ?? 0
        
        return CGFloat(selectedIndex) * hourWidth - totalWidth / 2
    }
    
    private func findWorstBand(in organs: [Organ: Band]) -> Band? {
        if organs.values.contains(.red) {
            return .red
        } else if organs.values.contains(.amber) {
            return .amber
        } else if organs.values.contains(.green) {
            return .green
        }
        return nil
    }
    
    private func bandColor(for band: Band?) -> Color {
        switch band {
        case .green:
            return .green.opacity(0.6)
        case .amber:
            return .orange.opacity(0.6)
        case .red:
            return .red.opacity(0.6)
        case .none:
            return .gray.opacity(0.3)
        }
    }
}
