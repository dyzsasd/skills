import '../../main.css';
import { createRoot } from 'react-dom/client';
import { HelloWidget } from './Hello.widget';

createRoot(document.getElementById('widget-root')!).render(<HelloWidget />);
