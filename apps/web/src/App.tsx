import { useState, useEffect } from 'react';
import { Organ, Insight, getAllInsights, API_BASE, checkApiHealth } from './lib/api';
import { BodyMap } from './components/BodyMap';
import { InsightCard } from './components/InsightCard';
import './App.css';

function App() {
  const [personId, setPersonId] = useState('U001');
  const [date, setDate] = useState(() => {
    const today = new Date();
    return today.toISOString().split('T')[0];
  });
  const [selectedOrgan, setSelectedOrgan] = useState<Organ | undefined>();
  const [insights, setInsights] = useState<Record<Organ, Insight | undefined>>({
    heart: undefined,
    brain: undefined,
    gut: undefined,
    muscle: undefined,
  });
  const [loadingAll, setLoadingAll] = useState(false);
  const [errorAll, setErrorAll] = useState<string | null>(null);
  const [apiStatus, setApiStatus] = useState<'checking' | 'connected' | 'offline'>('checking');

  // Check API health on mount and when API_BASE changes
  useEffect(() => {
    const checkHealth = async () => {
      setApiStatus('checking');
      try {
        const isHealthy = await checkApiHealth();
        setApiStatus(isHealthy ? 'connected' : 'offline');
      } catch (error) {
        console.error('[Sentient] Health check failed:', error);
        setApiStatus('offline');
      }
    };

    checkHealth();
  }, [API_BASE]);

  const fetchInsights = async () => {
    setLoadingAll(true);
    setErrorAll(null);
    try {
      const results = await getAllInsights(personId, date);
      setInsights(results);
    } catch (error) {
      console.error('[Sentient] Failed to fetch insights:', error);
      setErrorAll(error instanceof Error ? error.message : 'Failed to fetch insights');
      
      // Set fallback insights even on error
      setInsights({
        heart: {
          organ: 'heart',
          score: NaN,
          band: 'amber',
          drivers: ['Error fetching heart insight'],
          action: 'Check connection',
          why: 'Failed to load heart data'
        },
        brain: {
          organ: 'brain',
          score: NaN,
          band: 'amber',
          drivers: ['Error fetching brain insight'],
          action: 'Check connection',
          why: 'Failed to load brain data'
        },
        gut: {
          organ: 'gut',
          score: NaN,
          band: 'amber',
          drivers: ['Error fetching gut insight'],
          action: 'Check connection',
          why: 'Failed to load gut data'
        },
        muscle: {
          organ: 'muscle',
          score: NaN,
          band: 'amber',
          drivers: ['Error fetching muscle insight'],
          action: 'Check connection',
          why: 'Failed to load muscle data'
        }
      });
    } finally {
      setLoadingAll(false);
    }
  };

  useEffect(() => {
    fetchInsights();
  }, [personId, date]);

  // Auto-select worst organ if none selected
  useEffect(() => {
    if (!selectedOrgan && !loadingAll) {
      const organs: Organ[] = ['heart', 'brain', 'gut', 'muscle'];
      let worstOrgan: Organ | undefined;
      let worstScore = 100;
      let worstBandPriority = 0; // 0=green, 1=amber, 2=red

      for (const organ of organs) {
        const insight = insights[organ];
        if (insight && !isNaN(insight.score)) {
          const bandPriority = insight.band === 'red' ? 2 : insight.band === 'amber' ? 1 : 0;
          if (bandPriority > worstBandPriority || 
              (bandPriority === worstBandPriority && insight.score < worstScore)) {
            worstOrgan = organ;
            worstScore = insight.score;
            worstBandPriority = bandPriority;
          }
        }
      }
      
      if (worstOrgan) {
        setSelectedOrgan(worstOrgan);
      }
    }
  }, [insights, selectedOrgan, loadingAll]);

  const handleOrganSelect = (organ: Organ) => {
    setSelectedOrgan(organ);
  };

  const selectedInsight = selectedOrgan ? insights[selectedOrgan] : undefined;

  return (
    <div className="app">
      {/* Status Bar */}
      <div className="status-bar">
        <div className={`status-indicator ${apiStatus === 'connected' ? 'status-ok' : 'status-bad'}`}>
          API: {apiStatus === 'checking' ? 'Checking...' : apiStatus === 'connected' ? 'Connected' : 'Offline'}
        </div>
        <div className="status-info">
          {API_BASE}
        </div>
      </div>

      <header className="app-header">
        <h1>Sentient Health Monitor</h1>
        <div className="controls">
          <div className="control-group">
            <label htmlFor="personId">Person ID:</label>
            <input
              id="personId"
              type="text"
              value={personId}
              onChange={(e) => setPersonId(e.target.value)}
              placeholder="Enter person ID"
            />
          </div>
          <div className="control-group">
            <label htmlFor="date">Date:</label>
            <input
              id="date"
              type="date"
              value={date}
              onChange={(e) => setDate(e.target.value)}
            />
          </div>
          <button 
            onClick={fetchInsights}
            disabled={loadingAll}
            className="refresh-btn"
          >
            {loadingAll ? 'Loading...' : 'Refresh'}
          </button>
        </div>
      </header>

      <main className="app-main">
        {/* Non-blocking error display */}
        {errorAll && (
          <div className="error-banner">
            <span>⚠️ {errorAll}</span>
            <button onClick={fetchInsights} className="retry-btn-small">
              Retry
            </button>
          </div>
        )}

        <div className="body-section">
          <BodyMap
            personId={personId}
            date={date}
            insights={insights}
            selected={selectedOrgan}
            onSelect={handleOrganSelect}
          />
        </div>
        
        <div className="insight-section">
          <InsightCard
            insight={selectedInsight}
            organ={selectedOrgan}
            loading={loadingAll}
            error={errorAll}
          />
        </div>
      </main>
    </div>
  );
}

export default App;
