interface TimelineDay {
  date: string;
  band: 'green' | 'amber' | 'red' | null;
}

interface TimelineProps {
  days: TimelineDay[];
  selected: string;
  onSelect: (date: string) => void;
}

export function Timeline({ days, selected, onSelect }: TimelineProps) {
  const getBandClass = (band: 'green' | 'amber' | 'red' | null) => {
    if (!band) return 'timeline-bar--null';
    return `timeline-bar--${band}`;
  };

  const getHeight = (band: 'green' | 'amber' | 'red' | null) => {
    if (!band) return '20%';
    switch (band) {
      case 'green': return '60%';
      case 'amber': return '80%';
      case 'red': return '100%';
      default: return '20%';
    }
  };

  return (
    <div className="panel" style={{ padding: '20px' }}>
      <div className="timeline">
        <div className="timeline-header">Last 14 Days</div>
        <div className="timeline-bars">
          {days.map((day) => (
            <button
              key={day.date}
              className={`timeline-bar ${getBandClass(day.band)} ${selected === day.date ? 'selected' : ''}`}
              style={{ height: getHeight(day.band) }}
              onClick={() => onSelect(day.date)}
              aria-label={`${day.date}: ${day.band || 'no data'}`}
              type="button"
            />
          ))}
        </div>
      </div>
    </div>
  );
}
