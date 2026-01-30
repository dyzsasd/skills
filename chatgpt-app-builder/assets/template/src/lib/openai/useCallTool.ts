import { useCallback, useState } from 'react';

interface CallToolState {
  loading: boolean;
  error: Error | null;
}

export function useCallTool(): [
  (toolName: string, args: Record<string, unknown>) => Promise<unknown>,
  CallToolState,
] {
  const [state, setState] = useState<CallToolState>({
    loading: false,
    error: null,
  });

  const callTool = useCallback(async (toolName: string, args: Record<string, unknown>) => {
    if (typeof window === 'undefined' || !window.openai?.callTool) {
      console.warn('[useCallTool] window.openai.callTool not available');
      return null;
    }

    setState({ loading: true, error: null });

    try {
      const result = await window.openai.callTool(toolName, args);
      setState({ loading: false, error: null });
      return result;
    } catch (err) {
      const error = err instanceof Error ? err : new Error(String(err));
      setState({ loading: false, error });
      throw error;
    }
  }, []);

  return [callTool, state];
}
