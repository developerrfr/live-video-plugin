import { registerPlugin } from '@capacitor/core';

import type { LiveVideoPluginPlugin } from './definitions';

const LiveVideoPlugin = registerPlugin<LiveVideoPluginPlugin>('LiveVideoPlugin', {
  web: () => import('./web').then((m) => new m.LiveVideoPluginWeb()),
});

export * from './definitions';
export { LiveVideoPlugin };
