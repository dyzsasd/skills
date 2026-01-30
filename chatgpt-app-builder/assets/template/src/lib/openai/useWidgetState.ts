import { useState, useCallback, useEffect, useSyncExternalStore } from 'react';

const SET_GLOBALS_EVENT_TYPE = 'openai:set_globals';

function useWidgetStateFromWindow<T extends Record<string, unknown>>(): T | null {
  return useSyncExternalStore(
    (onChange) => {
      const handleSetGlobal = (event: CustomEvent) => {
        const globals = event.detail?.globals;
        if (globals && 'widgetState' in globals) {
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
      return (window.openai?.widgetState as T) || null;
    },
    () => null,
  );
}

export function useWidgetState<T extends Record<string, unknown>>(
  initialState: T,
): [T, (partial: Partial<T>) => void] {
  const widgetStateFromWindow = useWidgetStateFromWindow<T>();

  const [state, setLocalState] = useState<T>(() => {
    if (widgetStateFromWindow) {
      return { ...initialState, ...widgetStateFromWindow };
    }
    return initialState;
  });

  useEffect(() => {
    if (widgetStateFromWindow) {
      setLocalState((prev) => ({ ...prev, ...widgetStateFromWindow }));
    }
  }, [widgetStateFromWindow]);

  const setState = useCallback((partial: Partial<T>) => {
    setLocalState((prev) => {
      const next = { ...prev, ...partial };

      if (typeof window !== 'undefined' && window.openai?.setWidgetState) {
        window.openai.setWidgetState(next);
      }

      return next;
    });
  }, []);

  return [state, setState];
}
