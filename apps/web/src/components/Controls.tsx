interface ControlsProps {
  personId: string;
  date: string;
  onPerson: (id: string) => void;
  onDate: (d: string) => void;
  onRefresh: () => void;
}

const PERSON_OPTIONS = [
  { id: 'U001', label: 'U001' },
  { id: 'UGOOD', label: 'UGOOD' },
  { id: 'UBAD', label: 'UBAD' },
];

export function Controls({ personId, date, onPerson, onDate, onRefresh }: ControlsProps) {
  return (
    <div className="panel" style={{ padding: '24px' }}>
      <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
        <div>
          <label htmlFor="person-select" style={{ 
            display: 'block', 
            fontSize: '14px', 
            fontWeight: '600', 
            color: 'var(--text-primary)', 
            marginBottom: '8px' 
          }}>
            Person ID
          </label>
          <div className="segment">
            {PERSON_OPTIONS.map((option) => (
              <button
                key={option.id}
                className={`segment-option ${personId === option.id ? 'active' : ''}`}
                onClick={() => onPerson(option.id)}
                type="button"
              >
                {option.label}
              </button>
            ))}
          </div>
        </div>

        <div>
          <label htmlFor="date-input" style={{ 
            display: 'block', 
            fontSize: '14px', 
            fontWeight: '600', 
            color: 'var(--text-primary)', 
            marginBottom: '8px' 
          }}>
            Date
          </label>
          <input
            id="date-input"
            type="date"
            value={date}
            onChange={(e) => onDate(e.target.value)}
            className="input"
            style={{ width: '100%' }}
          />
        </div>

        <button
          onClick={onRefresh}
          className="btn btn-primary"
          style={{ width: '100%' }}
          type="button"
        >
          Refresh
        </button>
      </div>
    </div>
  );
}
