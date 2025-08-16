import { useState, useEffect } from 'react';
import type { Organ, Insight } from './lib/api';
import { getAllInsights, checkApiHealth, getBatchInsights } from './lib/api';
import { StatusBar } from './components/StatusBar';
import { Controls } from './components/Controls';
import { BodyMap } from './components/BodyMap';
import { InsightCard } from './components/InsightCard';
import { Timeline } from './components/Timeline';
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
  const [timelineDays, setTimelineDays] = useState<Array<{date: string; band: 'green'|'amber'|'red'|null}>>([]);
  const [loadingTimeline, setLoadingTimeline] = useState(false);

  // Check API health on mount and every 30 seconds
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
    
    // Set up interval for health checks
    const interval = setInterval(checkHealth, 30000);
    return () => clearInterval(interval);
  }, []);

  const fetchInsights = async () => {
    setLoadingAll(true);
    setErrorAll(null);
    try {
      const results = await getAllInsights(personId, date);
      setInsights(results);
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : 'Failed to fetch insights';
      const base = import.meta.env.VITE_API_BASE;
      console.warn(`${base}/v1/insights/all`, errorMessage);
      setErrorAll(errorMessage);
      
      // Set fallback insights even on error
      setInsights({
        heart: {
          organ: 'heart',
          score: null,
          band: null,
          drivers: ['Error fetching heart insight'],
          action: 'Check connection',
          why: 'Failed to load heart data'
        },
        brain: {
          organ: 'brain',
          score: null,
          band: null,
          drivers: ['Error fetching brain insight'],
          action: 'Check connection',
          why: 'Failed to load brain data'
        },
        gut: {
          organ: 'gut',
          score: null,
          band: null,
          drivers: ['Error fetching gut insight'],
          action: 'Check connection',
          why: 'Failed to load gut data'
        },
        muscle: {
          organ: 'muscle',
          score: null,
          band: null,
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

  // Fetch timeline data
  useEffect(() => {
    const fetchTimeline = async () => {
      setLoadingTimeline(true);
      try {
        const endDate = new Date(date);
        const startDate = new Date(endDate);
        startDate.setDate(endDate.getDate() - 13); // 14 days total
        
        const batchData = await getBatchInsights(
          personId, 
          startDate.toISOString().split('T')[0], 
          endDate.toISOString().split('T')[0]
        );
        
        const days = batchData.map(day => {
          const organs = [day.heart, day.brain, day.gut, day.muscle];
          const bands = organs.map(org => org?.band).filter(Boolean) as ('green'|'amber'|'red')[];
          
          let worstBand: 'green'|'amber'|'red'|null = null;
          if (bands.includes('red')) worstBand = 'red';
          else if (bands.includes('amber')) worstBand = 'amber';
          else if (bands.includes('green')) worstBand = 'green';
          
          return { date: day.date, band: worstBand };
        });
        
        setTimelineDays(days);
      } catch (error) {
        console.warn('Failed to fetch timeline data:', error);
        setTimelineDays([]);
      } finally {
        setLoadingTimeline(false);
      }
    };

    if (apiStatus === 'connected') {
      fetchTimeline();
    }
  }, [personId, date, apiStatus]);

  // Auto-select worst organ if none selected
  useEffect(() => {
    if (!selectedOrgan && !loadingAll) {
      const organs: Organ[] = ['heart', 'brain', 'gut', 'muscle'];
      let worstOrgan: Organ | undefined;
      let worstScore = 100;
      let worstBandPriority = 0; // 0=green, 1=amber, 2=red

      for (const organ of organs) {
        const insight = insights[organ];
        if (insight && typeof insight.score === 'number' && Number.isFinite(insight.score) && insight.band) {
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

  const handleDateSelect = (newDate: string) => {
    setDate(newDate);
  };

  const selectedInsight = selectedOrgan ? insights[selectedOrgan] : undefined;

  return (
    <div className="app">
      <StatusBar online={apiStatus === 'connected'} />
      
      <div className="main-grid">
        <div>
          <Controls
            personId={personId}
            date={date}
            onPerson={setPersonId}
            onDate={setDate}
            onRefresh={fetchInsights}
          />
          
          {!loadingTimeline && timelineDays.length > 0 && (
            <Timeline
              days={timelineDays}
              selected={date}
              onSelect={handleDateSelect}
            />
          )}
        </div>
        
        <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
          {errorAll && (
            <div className="error-banner">
              <span>⚠️ {errorAll}</span>
              <button onClick={fetchInsights} className="retry-btn-small">
                Retry
              </button>
            </div>
          )}
          
          <BodyMap
            personId={personId}
            date={date}
            insights={insights}
            selected={selectedOrgan}
            onSelect={handleOrganSelect}
          />
        </div>
        
        <InsightCard
          insight={selectedInsight}
          organ={selectedOrgan}
          loading={loadingAll}
          error={errorAll}
        />
      </div>
    </div>
  );
}

export default App;
