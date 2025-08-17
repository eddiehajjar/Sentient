import SwiftUI

struct SystemsToggle: View {
    @Binding var selectedLayer: SystemLayer
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(SystemLayer.allCases, id: \.self) { layer in
                Button(action: {
                    selectedLayer = layer
                }) {
                    Text(layer.rawValue)
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(selectedLayer == layer ? Color.accentColor : Color.clear)
                        )
                        .foregroundColor(selectedLayer == layer ? .white : .primary)
                }
                .buttonStyle(PlainButtonStyle())
                
                if layer != SystemLayer.allCases.last {
                    Divider()
                        .frame(height: 20)
                }
            }
        }
        .padding(4)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}
