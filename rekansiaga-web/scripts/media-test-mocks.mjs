// Authorization/content unit tests isolate media resolution. Browser QA exercises
// the real module graph; these mocks never grant access or perform network I/O.
class ApiError extends Error {
  constructor(status, code) { super(code); this.status = status; this.code = code }
}
export const mediaTestMocks = {
  '../content/eventMedia': { resolveEventImages: async () => ({}) },
  './eventMedia': { resolveEventImages: async () => ({}) },
  './articleMedia': { resolveArticleCover: async () => undefined },
  '../../../supabase/functions/_shared/reportContract': { ApiError },
}
