import type { Organ, Insight } from '../lib/api';

interface InsightCardProps {
  insight?: Insight;
  organ?: Organ;
  loading?: boolean;
  error?: string | null;
}

export function InsightCard({ insight, organ, loading, error }: InsightCardProps) {
  if (loading) {
    return (
      <div className="panel" style={{ padding: '24px' }}>
        <div className="loading">Loading insights...</div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="panel" style={{ padding: '24px' }}>
        <div className="error">Error: {error}</div>
      </div>
    );
  }

  if (!insight) {
    return (
      <div className="panel" style={{ padding: '24px' }}>
        <div className="no-selection">Select an organ to view insights</div>
      </div>
    );
  }

  const scoreText = (typeof insight?.score === 'number' && Number.isFinite(insight.score)) ? Math.round(insight.score) : '—';
  const showAmberBand = !insight || error || !insight.band;
  
  return (
    <div className="panel" style={{ padding: '24px' }}>
      <div className="insight-card">
        <div className="insight-header">
          <h2 className="organ-name">{insight.organ.charAt(0).toUpperCase() + insight.organ.slice(1)}</h2>
          <span className={`band ${showAmberBand ? 'band--amber' : `band--${insight.band || 'amber'}`}`}>
            {showAmberBand ? 'AMBER' : (insight.band || 'amber').toUpperCase()}
          </span>
        </div>

        <div className="score-section">
          <div className="score">{scoreText}</div>
          <div className="score-label">Health Score</div>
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
          <h3>Why This Matters</h3>
          <div className="why">{insight.why}</div>
        </div>
      </div>
    </div>
  );
}
