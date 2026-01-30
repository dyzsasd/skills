import { useSyncExternalStore } from 'react';

const SET_GLOBALS_EVENT_TYPE = 'openai:set_globals';

export function useToolOutput<T = Record<string, unknown>>(): T | null {
  return useSyncExternalStore(
    (onChange) => {
      const handleSetGlobal = (event: CustomEvent) => {
        const globals = event.detail?.globals;
        if (globals && 'toolOutput' in globals) {
          onChange();
        }
      };

      window.addEventListener(SET_GLOBALS_EVENT_TYPE, handleSetGlobal as EventListener, {
        passive: true,
      });

      return () => {
        window.removeEventListener(SET_GLOBALS_EVENT_TYPE, handleSetGlobal as EventListener);
      };
    },
    () => {
      if (typeof window === 'undefined') return null;
      if (!window.openai?.toolOutput) return null;
      return window.openai.toolOutput as T;
    },
    () => null,
  );
}
