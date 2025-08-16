import { Organ, Insight } from '../lib/api';

interface BodyMapProps {
  personId: string;
  date: string;
  insights: Record<Organ, Insight | undefined>;
  selected?: Organ;
  onSelect: (organ: Organ) => void;
}

export function BodyMap({ insights, selected, onSelect }: BodyMapProps) {
  const handleKeyDown = (event: React.KeyboardEvent, organ: Organ) => {
    if (event.key === 'Enter' || event.key === ' ') {
      event.preventDefault();
      onSelect(organ);
    }
  };

  const getOrganClass = (organ: Organ) => {
    const insight = insights[organ];
    if (!insight) return 'organ--green';
    
    const baseClass = `organ--${insight.band}`;
    const activeClass = selected === organ ? ' organ--active' : '';
    const pulseClass = (insight.band === 'red' || insight.band === 'amber') ? ' pulse' : '';
    
    return baseClass + activeClass + pulseClass;
  };

  return (
    <div className="body-map">
      <svg
        viewBox="0 0 360 720"
        className="hologram-body"
        aria-label="Human body hologram with organ stress indicators"
      >
        <defs>
          <linearGradient id="holoGrad" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor="#00e5a8" />
            <stop offset="100%" stopColor="#00ffa6" />
          </linearGradient>
          <filter id="glow">
            <feDropShadow dx="0" dy="0" stdDeviation="3" floodColor="#00ffa6" floodOpacity="0.6" />
          </filter>
        </defs>

        {/* Hologram silhouette */}
        <g className="silhouette scanlines">
          {/* Head */}
          <ellipse cx="180" cy="75" rx="35" ry="40" />
          
          {/* Torso */}
          <path d="M 145 115 Q 145 200 145 300 Q 145 400 145 450 L 215 450 Q 215 400 215 300 Q 215 200 215 115 Z" />
          
          {/* Arms */}
          <path d="M 145 140 Q 120 160 100 200 Q 80 240 85 280 Q 90 320 110 350" strokeWidth="8" fill="none" />
          <path d="M 215 140 Q 240 160 260 200 Q 280 240 275 280 Q 270 320 250 350" strokeWidth="8" fill="none" />
          
          {/* Legs */}
          <path d="M 145 450 L 130 550 L 120 650" strokeWidth="10" fill="none" />
          <path d="M 215 450 L 230 550 L 240 650" strokeWidth="10" fill="none" />
        </g>

        {/* Organ regions */}
        <circle
          cx="180"
          cy="75"
          r="22"
          className={`organ ${getOrganClass('brain')}`}
          aria-hidden="true"
        />
        
        <circle
          cx="180"
          cy="200"
          r="16"
          className={`organ ${getOrganClass('heart')}`}
          aria-hidden="true"
        />
        
        <ellipse
          cx="180"
          cy="265"
          rx="22"
          ry="18"
          className={`organ ${getOrganClass('gut')}`}
          aria-hidden="true"
        />
        
        <circle
          cx="115"
          cy="215"
          r="16"
          className={`organ ${getOrganClass('muscle')}`}
          aria-hidden="true"
        />

        {/* Interactive hotspots */}
        <circle
          cx="180"
          cy="75"
          r="25"
          className="hotspot"
          role="button"
          tabIndex={0}
          aria-label="Brain - Click to view insights"
          onClick={() => onSelect('brain')}
          onKeyDown={(e) => handleKeyDown(e, 'brain')}
        />
        
        <circle
          cx="180"
          cy="200"
          r="20"
          className="hotspot"
          role="button"
          tabIndex={0}
          aria-label="Heart - Click to view insights"
          onClick={() => onSelect('heart')}
          onKeyDown={(e) => handleKeyDown(e, 'heart')}
        />
        
        <ellipse
          cx="180"
          cy="265"
          rx="25"
          ry="20"
          className="hotspot"
          role="button"
          tabIndex={0}
          aria-label="Gut - Click to view insights"
          onClick={() => onSelect('gut')}
          onKeyDown={(e) => handleKeyDown(e, 'gut')}
        />
        
        <circle
          cx="115"
          cy="215"
          r="20"
          className="hotspot"
          role="button"
          tabIndex={0}
          aria-label="Muscle - Click to view insights"
          onClick={() => onSelect('muscle')}
          onKeyDown={(e) => handleKeyDown(e, 'muscle')}
        />
      </svg>
    </div>
  );
}
