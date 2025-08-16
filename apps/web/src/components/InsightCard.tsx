import { Organ, Insight } from '../lib/api';

interface InsightCardProps {
  insight?: Insight;
  organ?: Organ;
  loading?: boolean;
  error?: string | null;
}

export function InsightCard({ insight, organ, loading, error }: InsightCardProps) {
  if (loading) {
    return (
      <div className="insight-card" aria-live="polite">
        <div className="loading">Loading insights...</div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="insight-card" aria-live="polite">
        <div className="error">Error: {error}</div>
      </div>
    );
  }

  if (!insight) {
    return (
      <div className="insight-card" aria-live="polite">
        <div className="no-selection">Select an organ to view insights</div>
      </div>
    );
  }

  return (
    <div className="insight-card" aria-live="polite">
      <div className="insight-header">
        <h2 className="organ-name">{insight.organ.charAt(0).toUpperCase() + insight.organ.slice(1)}</h2>
        <span className={`band band--${insight.band}`}>
          {insight.band.toUpperCase()}
        </span>
      </div>

      <div className="score-section">
        <div className="score">{insight.score}</div>
        <div className="score-label">Readiness Score</div>
      </div>

      <div className="action-section">
        <h3>Recommended Action</h3>
        <div className="action">{insight.action}</div>
      </div>

      <div className="drivers-section">
        <h3>Key Drivers</h3>
        <div className="drivers">
          {insight.drivers.slice(0, 3).map((driver, index) => (
            <span key={index} className="driver-chip">
              {driver}
            </span>
          ))}
        </div>
      </div>

      <div className="why-section">
        <h3>Summary</h3>
        <p className="why">{insight.why}</p>
      </div>
    </div>
  );
}
