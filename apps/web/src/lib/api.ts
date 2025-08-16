export type Organ = 'heart' | 'brain' | 'gut' | 'muscle';
export type Band = 'green' | 'amber' | 'red';

export interface Insight {
  organ: Organ;
  score: number | null;
  band: Band | null;
  drivers: string[];
  action: string;
  why: string;
}

export interface ApiError {
  type: 'network' | 'api' | 'validation';
  message: string;
  organ?: Organ;
}

const RAW = (import.meta as any).env?.VITE_API_BASE as string | undefined;
export const API_BASE = (() => { 
  try { 
    return RAW && new URL(RAW).toString(); 
  } catch { 
    return "http://127.0.0.1:8000"; 
  } 
})();
console.info("[Sentient] API_BASE resolved ->", API_BASE);

async function safeFetch(url: string): Promise<Response> {
  try {
    const response = await fetch(url, {
      signal: AbortSignal.timeout(10000), // 10 second timeout
    });
    return response;
  } catch (error) {
    if (error instanceof Error) {
      throw new Error(`Network error: ${error.message}`);
    }
    throw new Error('Unknown network error');
  }
}

export async function getOrganInsight(
  organ: Organ,
  personId: string,
  date: string
): Promise<Insight> {
  try {
    const url = `${API_BASE}/v1/insights/${organ}?person_id=${encodeURIComponent(personId)}&date=${encodeURIComponent(date)}`;
    const response = await safeFetch(url);
    
    if (!response.ok) {
      throw new Error(`API error: ${response.status} ${response.statusText}`);
    }
    
    const data = await response.json();
    
    // Validate response structure
    if (!data.organ || !data.score || !data.band || !data.drivers || !data.action || !data.why) {
      throw new Error('Invalid API response structure');
    }
    
    return data;
  } catch (error) {
    console.error(`[Sentient] Failed to fetch ${organ} insight:`, error);
    throw error instanceof Error ? error : new Error('Unknown error occurred');
  }
}

export async function getAllInsights(
  personId: string,
  date: string
): Promise<Record<Organ, Insight>> {
  const base = import.meta.env.VITE_API_BASE;
  const url = `${base}/v1/insights/all?person_id=${encodeURIComponent(personId)}&date=${date}&fallback=true`;
  const r = await fetch(url, { signal: (AbortSignal as any).timeout?.(10000) ?? undefined });
  if (!r.ok) throw new Error(`all insights ${r.status}`);
  const j = await r.json();
  return j.organs as Record<Organ, Insight>;
}

export async function checkApiHealth(): Promise<boolean> {
  try {
    const base = import.meta.env.VITE_API_BASE;
    const response = await fetch(`${base}/v1/health`, { signal: (AbortSignal as any).timeout?.(5000) ?? undefined });
    return response.ok;
  } catch (error) {
    console.error('[Sentient] API health check failed:', error);
    return false;
  }
}

export async function getBatchInsights(personId: string, start: string, end: string): Promise<Array<{date: string; heart: {band: Band|null}; brain: {band: Band|null}; gut: {band: Band|null}; muscle: {band: Band|null}}>> {
  const base = import.meta.env.VITE_API_BASE;
  const url = `${base}/v1/insights/batch?person_id=${encodeURIComponent(personId)}&start=${start}&end=${end}`;
  const r = await fetch(url, { signal: (AbortSignal as any).timeout?.(10000) ?? undefined });
  if (!r.ok) throw new Error(`batch insights ${r.status}`);
  const j = await r.json();
  return j.days || [];
}
