import { WebPlugin } from '@capacitor/core';

import type { LiveVideoPluginPlugin } from './definitions';

export class LiveVideoPluginWeb extends WebPlugin implements LiveVideoPluginPlugin {
  async echo(options: { value: string }): Promise<{ value: string }> {
    console.log('ECHO', options);
    return options;
  }
  startStream(): Promise<void> {
    throw new Error('LiveVideo is not available on web.');
  }
  stopStream(): Promise<void> {
    throw new Error('LiveVideo is not available on web.');
  }
}
