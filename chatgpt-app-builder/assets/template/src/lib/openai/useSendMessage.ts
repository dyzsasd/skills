import { useCallback, useState } from 'react';

interface SendMessageState {
  sending: boolean;
  error: Error | null;
}

export function useSendMessage(): [(prompt: string) => Promise<void>, SendMessageState] {
  const [state, setState] = useState<SendMessageState>({
    sending: false,
    error: null,
  });

  const sendMessage = useCallback(async (prompt: string) => {
    if (typeof window === 'undefined' || !window.openai?.sendFollowUpMessage) {
      console.warn('[useSendMessage] window.openai.sendFollowUpMessage not available');
      return;
    }

    setState({ sending: true, error: null });

    try {
      await window.openai.sendFollowUpMessage({ prompt });
      setState({ sending: false, error: null });
    } catch (err) {
      const error = err instanceof Error ? err : new Error(String(err));
      setState({ sending: false, error });
      throw error;
    }
  }, []);

  return [sendMessage, state];
}
