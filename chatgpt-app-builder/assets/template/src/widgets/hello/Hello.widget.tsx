import { useEffect } from 'react';
import { useToolOutput, useOpenAiGlobal, useSendMessage } from '@/lib/openai';
import { AppsSDKUIProvider } from '@openai/apps-sdk-ui/components/AppsSDKUIProvider';
import { Button } from '@openai/apps-sdk-ui/components/Button';

interface HelloData {
  greeting: string;
  timestamp: string;
}

function useInitColorScheme() {
  const theme = useOpenAiGlobal('theme');
  
  useEffect(() => {
    if (theme) {
      document.documentElement.classList.toggle('dark', theme === 'dark');
    }
  }, [theme]);
}

function HelloContent() {
  const data = useToolOutput<HelloData>();
  const [sendMessage, { sending }] = useSendMessage();
  
  useInitColorScheme();
  
  if (!data) {
    return (
      <div className="flex items-center justify-center p-8">
        <div className="animate-pulse text-gray-500">Loading...</div>
      </div>
    );
  }
  
  const handleAskMore = async () => {
    await sendMessage('Tell me more about this greeting');
  };
  
  return (
    <div className="p-6 text-center">
      <h1 className="text-2xl font-bold text-gray-900 dark:text-white mb-4">
        {data.greeting}
      </h1>
      {data.timestamp && (
        <p className="text-sm text-gray-500 dark:text-gray-400 mb-6">
          Generated at: {new Date(data.timestamp).toLocaleString()}
        </p>
      )}
      <Button onClick={handleAskMore} disabled={sending}>
        {sending ? 'Sending...' : 'Ask More'}
      </Button>
    </div>
  );
}

export function HelloWidget() {
  return (
    <AppsSDKUIProvider>
      <HelloContent />
    </AppsSDKUIProvider>
  );
}
