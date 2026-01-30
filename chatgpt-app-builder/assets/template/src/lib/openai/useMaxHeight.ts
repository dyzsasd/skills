import { useOpenAiGlobal } from './useOpenAiGlobal';

export function useMaxHeight(): number {
  return useOpenAiGlobal('maxHeight') ?? (typeof window !== 'undefined' ? window.innerHeight : 0);
}
