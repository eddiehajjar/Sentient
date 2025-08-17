import SwiftUI

struct MicroCoach: View {
    let insights: [Organ: Insight]
    let vitals: Vitals
    
    private var coachResult: MicroCoachResult {
        return microCoach(for: insights, vitals: vitals)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(.yellow)
                Text("Micro-Coach")
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
            }
            
            // Headline
            Text(coachResult.headline)
                .font(.title3)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            // Steps
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(coachResult.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1).")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 20, alignment: .leading)
                        
                        Text(step)
                            .font(.body)
                            .foregroundColor(.primary)
                    }
                }
            }
            
            // ETA
            HStack {
                Image(systemName: "clock")
                    .foregroundColor(.secondary)
                Text(coachResult.eta)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(12)
    }
    
    // MARK: - Micro-Coach Logic
    
    private func microCoach(for insights: [Organ: Insight], vitals: Vitals) -> MicroCoachResult {
        // Analyze current state
        let redOrgans = insights.values.filter { $0.band == .red }
        let amberOrgans = insights.values.filter { $0.band == .amber }
        let greenOrgans = insights.values.filter { $0.band == .green }
        
        let hasRed = !redOrgans.isEmpty
        let hasAmber = !amberOrgans.isEmpty
        let hasGreen = !greenOrgans.isEmpty
        
        // Check for specific stress patterns
        let lowHRV = vitals.hrv != nil && vitals.hrv! < 30
        let highTemp = vitals.temp != nil && vitals.temp! > 37.5
        let highBPM = vitals.bpm != nil && vitals.bpm! > 100
        
        // Rule-based recommendations
        if hasRed {
            return redZoneRecommendation(organs: redOrgans, vitals: vitals)
        } else if hasAmber && (lowHRV || highTemp) {
            return stressRecommendation(vitals: vitals)
        } else if hasAmber {
            return amberZoneRecommendation(organs: amberOrgans)
        } else if hasGreen {
            return greenZoneRecommendation()
        } else {
            return defaultRecommendation()
        }
    }
    
    private func redZoneRecommendation(organs: [Insight], vitals: Vitals) -> MicroCoachResult {
        let organNames = organs.map { $0.organ.displayName }.joined(separator: ", ")
        
        var steps: [String] = []
        var eta = "~24-48 hours"
        
        if vitals.temp != nil && vitals.temp! > 38.0 {
            steps = [
                "Rest immediately and avoid physical activity",
                "Stay hydrated with water or electrolyte drinks",
                "Monitor temperature every 2 hours",
                "Consider consulting a healthcare provider if symptoms persist"
            ]
            eta = "~12-24 hours with rest"
        } else if vitals.hrv != nil && vitals.hrv! < 20 {
            steps = [
                "Practice deep breathing exercises (4-7-8 technique)",
                "Take a 20-minute walk in nature",
                "Reduce caffeine and screen time",
                "Prioritize 8+ hours of sleep tonight"
            ]
            eta = "~6-12 hours with stress management"
        } else {
            steps = [
                "Take a 30-minute break from current activity",
                "Practice progressive muscle relaxation",
                "Drink water and eat a light, nutritious meal",
                "Plan for early bedtime tonight"
            ]
            eta = "~12-18 hours with recovery"
        }
        
        return MicroCoachResult(
            headline: "High stress detected in \(organNames)",
            steps: steps,
            eta: eta
        )
    }
    
    private func stressRecommendation(vitals: Vitals) -> MicroCoachResult {
        var steps: [String] = []
        var eta = "~6-12 hours"
        
        if vitals.hrv != nil && vitals.hrv! < 30 {
            steps = [
                "Take 5 deep breaths (inhale 4s, hold 4s, exhale 6s)",
                "Step outside for 10 minutes of fresh air",
                "Reduce workload for the next 2 hours",
                "Plan a relaxing evening activity"
            ]
            eta = "~4-8 hours with stress reduction"
        } else if vitals.temp != nil && vitals.temp! > 37.5 {
            steps = [
                "Stay hydrated with cool water",
                "Take a short walk in a cool environment",
                "Wear lighter clothing if possible",
                "Avoid strenuous activity for 2-3 hours"
            ]
            eta = "~3-6 hours with cooling"
        } else {
            steps = [
                "Practice 10 minutes of mindfulness",
                "Take a 15-minute break from screens",
                "Do some light stretching",
                "Plan a healthy meal for your next break"
            ]
            eta = "~2-4 hours with self-care"
        }
        
        return MicroCoachResult(
            headline: "Moderate stress detected - time for a reset",
            steps: steps,
            eta: eta
        )
    }
    
    private func amberZoneRecommendation(organs: [Insight]) -> MicroCoachResult {
        let organNames = organs.map { $0.organ.displayName }.joined(separator: ", ")
        
        let steps = [
            "Take a 10-minute movement break",
            "Practice 3 minutes of box breathing",
            "Drink a glass of water",
            "Check in with yourself in 2 hours"
        ]
        
        return MicroCoachResult(
            headline: "Moderate stress in \(organNames) - proactive care needed",
            steps: steps,
            eta: "~2-4 hours with attention"
        )
    }
    
    private func greenZoneRecommendation() -> MicroCoachResult {
        let steps = [
            "Maintain your current healthy habits",
            "Stay hydrated and well-rested",
            "Continue with your planned activities",
            "Check back in 4-6 hours"
        ]
        
        return MicroCoachResult(
            headline: "All systems in good condition - keep it up!",
            steps: steps,
            eta = "Maintain current state"
        )
    }
    
    private func defaultRecommendation() -> MicroCoachResult {
        let steps = [
            "Take a moment to check in with your body",
            "Practice 5 minutes of mindful breathing",
            "Stay hydrated and well-rested",
            "Monitor how you feel throughout the day"
        ]
        
        return MicroCoachResult(
            headline: "No data available - focus on general wellness",
            steps: steps,
            eta = "Check back in 2-4 hours"
        )
    }
}
