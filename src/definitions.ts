import { PluginListenerHandle } from "@capacitor/core";

declare module '@capacitor/core' {
  interface PluginRegistry {
    LiveVideoPlugin: LiveVideoPluginPlugin;
  }
}

export interface LiveVideoOptions {
  streamLink: string;
}

export interface LiveVideoPluginPlugin {
  echo(options: { value: string }): Promise<{ value: string }>;
  startStream(options: LiveVideoOptions): Promise<void>;
    stopStream(): Promise<void>;
    addListener(
        eventName: string,
        listenerFunc: () => void
    ): Promise<PluginListenerHandle>;
}
