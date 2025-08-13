# live-video-plugin

Live Video

## Install

```bash
npm install live-video-plugin
npx cap sync
```

## API

<docgen-index>

* [`echo(...)`](#echo)
* [`startStream(...)`](#startstream)
* [`stopStream()`](#stopstream)
* [`addListener(string, ...)`](#addlistenerstring-)
* [Interfaces](#interfaces)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

### echo(...)

```typescript
echo(options: { value: string; }) => Promise<{ value: string; }>
```

| Param         | Type                            |
| ------------- | ------------------------------- |
| **`options`** | <code>{ value: string; }</code> |

**Returns:** <code>Promise&lt;{ value: string; }&gt;</code>

--------------------


### startStream(...)

```typescript
startStream(options: LiveVideoOptions) => Promise<void>
```

| Param         | Type                                                          |
| ------------- | ------------------------------------------------------------- |
| **`options`** | <code><a href="#livevideooptions">LiveVideoOptions</a></code> |

--------------------


### stopStream()

```typescript
stopStream() => Promise<void>
```

--------------------


### addListener(string, ...)

```typescript
addListener(eventName: string, listenerFunc: () => void) => Promise<PluginListenerHandle>
```

| Param              | Type                       |
| ------------------ | -------------------------- |
| **`eventName`**    | <code>string</code>        |
| **`listenerFunc`** | <code>() =&gt; void</code> |

**Returns:** <code>Promise&lt;<a href="#pluginlistenerhandle">PluginListenerHandle</a>&gt;</code>

--------------------


### Interfaces


#### LiveVideoOptions

| Prop             | Type                |
| ---------------- | ------------------- |
| **`streamLink`** | <code>string</code> |


#### PluginListenerHandle

| Prop         | Type                                      |
| ------------ | ----------------------------------------- |
| **`remove`** | <code>() =&gt; Promise&lt;void&gt;</code> |

</docgen-api>
