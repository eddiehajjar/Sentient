export type Organ = 'heart' | 'brain' | 'gut' | 'muscle';

export interface Insight {
  organ: Organ;
  score: number;
  band: 'green' | 'amber' | 'red';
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
  const organs: Organ[] = ['heart', 'brain', 'gut', 'muscle'];
  const results: Record<Organ, Insight> = {} as Record<Organ, Insight>;
  
  // Fetch all organs in parallel, but handle individual failures gracefully
  const promises = organs.map(async (organ) => {
    try {
      const insight = await getOrganInsight(organ, personId, date);
      return { organ, insight, error: null };
    } catch (error) {
      console.error(`[Sentient] Failed to fetch ${organ}:`, error);
      return { 
        organ, 
        insight: null, 
        error: error instanceof Error ? error.message : 'Unknown error' 
      };
    }
  });
  
  const responses = await Promise.all(promises);
  
  for (const { organ, insight, error } of responses) {
    if (insight) {
      results[organ] = insight;
    } else {
      // Create a fallback insight for failed organs
      results[organ] = {
        organ,
        score: NaN,
        band: 'amber',
        drivers: [`Error fetching ${organ} insight`],
        action: 'Check connection',
        why: `Failed to load ${organ} data: ${error}`
      };
    }
  }
  
  return results;
}

export async function checkApiHealth(): Promise<boolean> {
  try {
    const response = await safeFetch(`${API_BASE}/v1/health`);
    return response.ok;
  } catch (error) {
    console.error('[Sentient] API health check failed:', error);
    return false;
  }
}
