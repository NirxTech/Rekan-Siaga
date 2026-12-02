export type OfficialSourceObservation = {
  id: string; source: string; dataset: string; name: string;
  status: 'fresh' | 'stale' | 'unavailable'; checkedAt: string;
  fetchedAt: string | null; sourceUrl: string | null; recordCount: number | null;
  latestSourceAt: string | null; errorCode: string | null;
  scope: 'official-source-only';
}
export function mapOfficialSourceObservation(input: { dataset: string; data?: any; error?: unknown; checkedAt?: string }): OfficialSourceObservation
