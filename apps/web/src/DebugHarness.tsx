import { useState, useEffect } from 'react';
import { API_BASE } from './lib/api';

interface HealthCheckResult {
  status: 'checking' | 'ok' | 'fail';
  response?: string;
  error?: string;
}

export default function DebugHarness() {
  const [healthCheck, setHealthCheck] = useState<HealthCheckResult>({ status: 'checking' });
  const [rootExists, setRootExists] = useState<boolean | null>(null);

  useEffect(() => {
    console.info('[Sentient] DebugHarness mounted');
    
    // Check if root element exists
    const rootEl = document.getElementById('root');
    setRootExists(rootEl !== null);
    
    // Ping API health
    const checkHealth = async () => {
      try {
        const response = await fetch(`${API_BASE}/v1/health`, {
          signal: AbortSignal.timeout(5000)
        });
        
        if (response.ok) {
          const data = await response.text();
          setHealthCheck({ status: 'ok', response: data });
        } else {
          setHealthCheck({ 
            status: 'fail', 
            error: `HTTP ${response.status}: ${response.statusText}` 
          });
        }
      } catch (error) {
        setHealthCheck({ 
          status: 'fail', 
          error: error instanceof Error ? error.message : 'Unknown error' 
        });
      }
    };
    
    checkHealth();
  }, []);

  const buildInfo = {
    userAgent: navigator.userAgent,
    time: new Date().toISOString(),
    nodeEnv: (import.meta as any).env?.MODE || 'unknown',
    apiBase: API_BASE
  };

  return (
    <div style={{
      padding: '2rem',
      fontFamily: 'monospace',
      fontSize: '14px',
      lineHeight: '1.4',
      background: '#1a1a1a',
      color: '#00ffa6',
      minHeight: '100vh'
    }}>
      <h1 style={{ color: '#fff', marginBottom: '2rem' }}>DebugHarness</h1>
      
      <div style={{ marginBottom: '2rem' }}>
        <h2 style={{ color: '#fff', marginBottom: '1rem' }}>API Status</h2>
        <div style={{ marginBottom: '0.5rem' }}>
          <strong>API_BASE:</strong> {API_BASE}
        </div>
        <div style={{ marginBottom: '0.5rem' }}>
          <strong>Health Check:</strong> 
          <span style={{ 
            color: healthCheck.status === 'ok' ? '#00ff00' : 
                   healthCheck.status === 'fail' ? '#ff0000' : '#ffff00',
            marginLeft: '0.5rem'
          }}>
            {healthCheck.status.toUpperCase()}
          </span>
        </div>
        {healthCheck.response && (
          <div style={{ marginBottom: '0.5rem' }}>
            <strong>Response:</strong> {healthCheck.response}
          </div>
        )}
        {healthCheck.error && (
          <div style={{ marginBottom: '0.5rem', color: '#ff0000' }}>
            <strong>Error:</strong> {healthCheck.error}
          </div>
        )}
      </div>

      <div style={{ marginBottom: '2rem' }}>
        <h2 style={{ color: '#fff', marginBottom: '1rem' }}>DOM Status</h2>
        <div style={{ marginBottom: '0.5rem' }}>
          <strong>Root Element:</strong> 
          <span style={{ 
            color: rootExists ? '#00ff00' : '#ff0000',
            marginLeft: '0.5rem'
          }}>
            {rootExists ? 'EXISTS' : 'MISSING'}
          </span>
        </div>
      </div>

      <div style={{ marginBottom: '2rem' }}>
        <h2 style={{ color: '#fff', marginBottom: '1rem' }}>Build Info</h2>
        <div style={{ 
          background: '#000', 
          padding: '1rem', 
          borderRadius: '4px',
          fontSize: '12px'
        }}>
          <pre style={{ margin: 0, whiteSpace: 'pre-wrap' }}>
            {JSON.stringify(buildInfo, null, 2)}
          </pre>
        </div>
      </div>

      <div style={{ marginBottom: '2rem' }}>
        <h2 style={{ color: '#fff', marginBottom: '1rem' }}>Actions</h2>
        <button 
          onClick={() => window.location.reload()}
          style={{
            background: '#00e5a8',
            color: '#000',
            border: 'none',
            padding: '0.5rem 1rem',
            borderRadius: '4px',
            cursor: 'pointer',
            marginRight: '1rem'
          }}
        >
          Reload Page
        </button>
        <button 
          onClick={() => window.location.href = window.location.href.split('?')[0]}
          style={{
            background: '#666',
            color: '#fff',
            border: 'none',
            padding: '0.5rem 1rem',
            borderRadius: '4px',
            cursor: 'pointer'
          }}
        >
          Exit Debug Mode
        </button>
      </div>
    </div>
  );
}
