import type { Organ, Insight } from '../lib/api';

interface BodyMapProps {
  personId: string;
  date: string;
  insights: Record<Organ, Insight | undefined>;
  selected?: Organ;
  onSelect: (organ: Organ) => void;
}

export function BodyMap({ personId, date, insights, selected, onSelect }: BodyMapProps) {
  const getOrganClass = (organ: Organ) => {
    const insight = insights[organ];
    if (!insight || !insight.band) return 'organ--amber';
    return `organ--${insight.band}`;
  };

  const getHotspotClass = (organ: Organ) => {
    const insight = insights[organ];
    const baseClass = 'hotspot';
    const organClass = getOrganClass(organ);
    const activeClass = selected === organ ? 'organ--active' : '';
    const pulseClass = insight?.band === 'amber' || insight?.band === 'red' ? 'pulse' : '';
    return `${baseClass} ${organClass} ${activeClass} ${pulseClass}`.trim();
  };

  const handleOrganClick = (organ: Organ) => {
    onSelect(organ);
  };

  const handleKeyDown = (event: React.KeyboardEvent, organ: Organ) => {
    if (event.key === 'Enter' || event.key === ' ') {
      event.preventDefault();
      onSelect(organ);
    }
  };

  return (
    <div className="panel" style={{ padding: '24px', display: 'flex', flexDirection: 'column', gap: '20px' }}>
      <div style={{ textAlign: 'center' }}>
        <h2 style={{ fontSize: '18px', fontWeight: '600', color: 'var(--text-primary)', margin: '0 0 8px 0' }}>
          Health Overview
        </h2>
        <p style={{ fontSize: '14px', color: 'var(--text-secondary)', margin: 0 }}>
          {personId} • {date}
        </p>
      </div>
      
      <div className="hologram-body">
        <div className="silhouette">
          <svg viewBox="0 0 200 300" fill="none" xmlns="http://www.w3.org/2000/svg">
            <defs>
              <linearGradient id="holoGrad" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stopColor="var(--holo-base)" stopOpacity="0.3"/>
                <stop offset="50%" stopColor="var(--holo-bright)" stopOpacity="0.6"/>
                <stop offset="100%" stopColor="var(--holo-base)" stopOpacity="0.3"/>
              </linearGradient>
            </defs>
            
            {/* Head */}
            <circle cx="100" cy="40" r="25" fill="url(#holoGrad)" opacity="0.8"/>
            
            {/* Body outline */}
            <path d="M60 65 Q100 85 140 65 L140 250 Q100 270 60 250 Z" fill="url(#holoGrad)" opacity="0.6"/>
            
            {/* Brain */}
            <circle 
              cx="100" 
              cy="40" 
              r="15" 
              className={getHotspotClass('brain')}
              onClick={() => handleOrganClick('brain')}
              onKeyDown={(e) => handleKeyDown(e, 'brain')}
              tabIndex={0}
              role="button"
              aria-label="Brain health"
            />
            
            {/* Heart */}
            <path 
              d="M85 80 Q100 70 115 80 Q120 90 115 100 Q100 110 85 100 Q80 90 85 80 Z" 
              className={getHotspotClass('heart')}
              onClick={() => handleOrganClick('heart')}
              onKeyDown={(e) => handleKeyDown(e, 'heart')}
              tabIndex={0}
              role="button"
              aria-label="Heart health"
            />
            
            {/* Gut */}
            <ellipse 
              cx="100" 
              cy="160" 
              rx="25" 
              ry="15" 
              className={getHotspotClass('gut')}
              onClick={() => handleOrganClick('gut')}
              onKeyDown={(e) => handleKeyDown(e, 'gut')}
              tabIndex={0}
              role="button"
              aria-label="Gut health"
            />
            
            {/* Muscle */}
            <path 
              d="M70 200 Q100 220 130 200 L130 240 Q100 260 70 240 Z" 
              className={getHotspotClass('muscle')}
              onClick={() => handleOrganClick('muscle')}
              onKeyDown={(e) => handleKeyDown(e, 'muscle')}
              tabIndex={0}
              role="button"
              aria-label="Muscle health"
            />
          </svg>
          <div className="scanlines"></div>
        </div>
      </div>
      
      <div style={{ display: 'flex', justifyContent: 'center', gap: '16px', flexWrap: 'wrap' }}>
        {(['heart', 'brain', 'gut', 'muscle'] as Organ[]).map((organ) => {
          const insight = insights[organ];
          const band = insight?.band || 'amber';
          return (
            <div key={organ} style={{ textAlign: 'center' }}>
              <div 
                className={`band band--${band}`}
                style={{ marginBottom: '4px' }}
              >
                {band.toUpperCase()}
              </div>
              <div style={{ fontSize: '12px', color: 'var(--text-secondary)', textTransform: 'capitalize' }}>
                {organ}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
