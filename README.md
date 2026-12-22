# Toast extension template

This is the starting point for a Toast Engine extension. It has two empty halves:

- a **native extension** (C++), which the engine loads as a library. Nodes, asset types, settings, Lua functions and renderers live here
- an **editor extension** (C#, Avalonia), which Toast Editor builds and loads next to it. Tool windows, viewport tools and asset editors live here

Neither half does anything yet. Every hook and host call you're likely to want is already in the files, commented out with a line on what it's for, so you uncomment what you need and delete what you don't. This README walks you through it. The engine documentation has the full manual and tutorials.

## 1. Make your copy

Click **Use this template** on GitHub (or copy the folder), clone it, and run the rename script once:

```sh
./scripts/rename.sh com.yourname.weather weather "Weather" "Your Name"
```

```powershell
./scripts/rename.ps1 -Id com.yourname.weather -Namespace weather -Name "Weather" -Author "Your Name"
```

The four values end up in these places:

| Value     | Example                | Where it goes                                                                                                                                  |
| --------- | ---------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| id        | `com.yourname.weather` | The manifest. Projects and other extensions refer to you by this id, so choose it once and keep it.                                            |
| namespace | `weather`              | Your C++ namespace, the Lua table scripts reach you through (`weather.*`), the export macro (`WEATHER_API`), and the `src/weather/` folder.    |
| Name      | `"Weather"`            | The display name in the editor, the folder your assets are mounted under (`core://Weather/`), and the C# extension class (`WeatherExtension`). |
| Author    | `"Your Name"`          | The manifest and file headers. Optional.                                                                                                       |

The script renames the files, rewrites the identifiers in them, and then deletes itself along with its twin.

## 2. Add it to a project

Open your project in Toast Editor, go to **Extensions**, and add the folder. A local folder is rebuilt and hot-reloaded every time you save, for both the C++ and the C# half. You can also add a git url, which is how other people will use your extension once you publish it.

When it loads, your extension shows up on the Extensions page (**Toast Engine > Extensions**) with the color and icon from the manifest. Nothing else happens yet, which is correct.

## What's in here

```
weather.toast                  the manifest
xmake.lua                      native build
src/weather/
  weather_extension.cpp        the Extension class: every hook, commented
editor/
  weather.editor.csproj        editor extension project
  WeatherExtension.cs             the IEditorExtension: every host call, commented
assets/                        mounted at core://Weather/ while loaded
scripts/                       the rename scripts (gone after renaming)
```

You don't need the editor extension? Delete `editor/`. You only want an editor extension? Keep the native half empty. The engine still needs a library to load, but an empty one costs nothing.

## The manifest

`example.toast` is a TOML file. Every field is commented in place, but these are the ones you'll change:

- `dependencies`: other extensions you need, either a git url (add a tag or branch after a space) or a folder relative to the manifest. They always load before you, and their public headers and libraries are available to your build. Two extensions can't depend on each other; the build stops and prints the cycle it found.
- `[Metadata] color` and `icon`: how the extension looks in the editor. Icons are [Lucide](https://lucide.dev/icons) names.
- `[Config] order`: among extensions that don't depend on each other, a higher order loads first. `after_dependencies = true` puts you as late as possible, which helps when you want to see what everything else registered.

## The native half

### How it runs

The engine builds the library with xmake, loads it, creates your `Extension` subclass through the `TOAST_EXTENSION` line, and calls its hooks at fixed points:

```
load library ─► init ─► (project opens) load ─► windowCreated
                                                   │
         ┌─────────────────── every frame ─────────┘
         ▼
   events ─► earlyTick ─► nodes tick ─► tick ─► layers ─► render
                              └─ fixed steps: nodes fixedTick ─► fixedTick

hot reload:  beforeReload ─► (world saved, libraries swapped, world rebuilt) ─► afterReload
shutdown:    unload ─► destroy ─► library freed
```

| Hook                           | When                                                                                                                    |
| ------------------------------ | ----------------------------------------------------------------------------------------------------------------------- |
| `init`                         | Right after the library loads, before any project. Register things here.                                                |
| `load`                         | A project is open and the world exists.                                                                                 |
| `windowCreated`                | The engine created its window. Renderers make their surface here. Not called in the editor, which has no engine window. |
| `earlyTick`                    | Every frame, after events and before nodes tick.                                                                        |
| `tick`                         | Every frame, after every node ticked.                                                                                   |
| `fixedTick`                    | Once per fixed step, after the nodes' own `fixedTick`. That can be zero, one or several times a frame.                  |
| `beforeReload` / `afterReload` | Around a hot reload of any extension, yours or not. Drop pointers into things that may go away.                         |
| `unload`                       | The project closes, or you're unloaded while one is open.                                                               |
| `destroy`                      | Last call before the library is freed.                                                                                  |

Most of what you register (node types, asset types, settings groups, Lua functions, layers, console commands) is tagged with your module and removed automatically on unload. That's why hot reload works, so use those APIs rather than globals that outlive your library.

### Building on its own

The editor builds the extension for you. To build it outside the editor, point `TOAST_SDK` at an engine SDK:

```sh
export TOAST_SDK=/path/to/toast-sdk     # PowerShell: $env:TOAST_SDK = "C:\path\to\toast-sdk"
xmake f -m releasedbg
xmake
```

If you ever used the editor, TOAST_SDK will already be set up for you

The `toast.extension` rule handles the export macro, the reflection code generation, the public headers, and the install layout. It also runs clang-format on your sources before each build. If you'd rather it didn't, add `set_values("toast.format", false)` to the target or set `TOAST_NO_FORMAT=1`.

Headers that use your export macro are copied to `include/` on every build, and those are what other extensions see. A header with nothing to export (an interface, a header-only struct) can opt in with an `@api WEATHER_API` line in its file comment.

### Recipes

These are the pieces people usually add first. Each one stands alone. The code uses `weather` and `WEATHER_API`; use whatever you renamed to.

#### A node

Nodes are the things in a scene. Tag a class with `[[ToastNode]]` and give it the export macro, and the reflection generator does the rest: the editor can add it, the inspector shows its `[[Reflect]]` fields, and Lua can read and write them.

```cpp
// src/weather/rain_node.hpp
#pragma once

#include <toast/world/node_3d.hpp>

namespace weather {

class [[ToastNode, Icon("cloud-rain"), Color("Blue")]] WEATHER_API RainNode : public toast::Node3D {
public:
	[[Reflect, Unit("mm/h"), Range(0, 200)]]
	f32 intensity = 10.0F;

	void tick();    // found by name, no override needed

	[[Reflect]]
	void stop();    // a button in the inspector, callable from Lua and the console
};

}
```

```cpp
// src/weather/rain_node.cpp
#include "rain_node.hpp"

#include <toast/time.hpp>

namespace weather {

void RainNode::tick() {
	// Time is in the global namespace, not toast::
	const f32 dt = static_cast<f32>(Time::delta());
	(void)dt;
}

void RainNode::stop() {
	intensity = 0.0F;
}

}
```

Lifecycle functions (`begin`, `tick`, `fixedTick`, `end`, `onEnable`...) are found by name. A node without `tick` costs nothing per frame.

#### Settings

A settings group shows up in the editor's project settings and in the console (`set weather.wind 3`).

```cpp
#include <toast/settings/group.hpp>

struct Settings : toast::params::Group<"weather"> {
	f32 wind = param(&wind, "wind", 1.0F, {.name = "Wind strength"});
	bool debug = param(&debug, "debug", false, {.name = "Draw debug shapes"});
};

auto settings() -> Settings& {
	static Settings s;
	return s;
}
```

Call `settings()` once in `init` so the group exists before the editor lists settings.

#### Lua functions

Everything you register through `ctx.lua()` lands in a table named after your namespace:

```cpp
void init(toast::ExtensionContext& ctx) override {
	auto lua = ctx.lua();
	lua.function("add", [](i32 a, i32 b) { return a + b; });
	lua.value("version", ctx.manifest().versionString());
}
```

```lua
print(weather.add(2, 3), weather.version)
```

A `[[ToastStruct]]` you return reaches Lua as a table with the same field names, and the generated autocomplete stubs know its shape.

#### A console command

```cpp
#include <toast/settings/console/commands.hpp>

toast::console::addCommand({
	.name = "rain",
	.usage = "rain <intensity>",
	.description = "Sets the intensity of every RainNode",
	.run = [](std::string_view args) -> toast::console::Result {
		if (args.empty()) {
			return {false, "usage: rain <intensity>"};
		}
		return {true, "done"};
	},
});
```

`run` is called on the main thread between frames, so it can touch the world. The command goes away when the extension unloads.

#### An asset type

Assets are files the engine loads by uri (`core://Weather/presets/storm.tweather`). Declare the type on the class. `load` turns bytes into the asset, and `create` is what **New...** in the asset browser writes. Add `import` when the type is made from a source file.

```cpp
#include <toast/assets/asset_type.hpp>

class [[ToastAsset(Extension(".tweather"), Name("Weather Preset"), Icon("cloud"))]] WEATHER_API Preset
    : public assets::Asset {
public:
	explicit Preset(std::string text) : m_text(std::move(text)) { }

	[[nodiscard]]
	auto type() const -> std::string_view override {
		return "weather_preset";
	}

	static auto load(std::vector<u8> bytes) -> std::unique_ptr<Preset> {
		return std::make_unique<Preset>(std::string(bytes.begin(), bytes.end()));
	}

	static auto create() -> std::vector<u8> {
		constexpr std::string_view text = "wind = 1\n";
		return {text.begin(), text.end()};
	}

private:
	std::string m_text;
};
```

#### Something that runs every frame without a node

Override `tick` on the extension, or push an application layer if you need to order it against other layers:

```cpp
class StatsLayer : public toast::ApplicationLayer {
	void tick() override { ++m_frames; }

	[[nodiscard]]
	auto name() const -> std::string_view override {
		return "weather stats";
	}

	u64 m_frames = 0;
};

// in init()
ctx.pushLayer(std::make_unique<StatsLayer>());
```

#### Work on other threads

`toast::ThreadPool::push(job)` returns a `std::future`. Keep it and wait on it yourself (in `unload` or `destroy` at the latest) so that no job of yours is still running when the library goes away.

#### Your own files

Anything in `assets/` is mounted at `core://<Name>/` while the extension is loaded. `ctx.coreUri("textures/logo.png")` builds the uri for you.

#### Tests

Uncomment the `extension-tests` target in `xmake.lua`, put test files in `tests/`, and run `xmake run extension-tests`.

## The editor half

Toast Editor looks for a `.csproj` in `editor/`. It builds the project against the editor SDK (`EditorExtension.props`), loads the assembly, and calls `Register` on your `IEditorExtension`. Saving a `.cs`, `.axaml` or `.csproj` file rebuilds and reloads the extension within a second. Everything you add through the host is removed when the extension unloads, so there's nothing to clean up by hand.

`WeatherExtension.cs` lists every host call, commented out:

| Call                      | What you get                                                                                                            |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `AddToastTool`            | A dockable panel: a drawer, a side dock or its own window                                                               |
| `AddTool`                 | A tool in the viewport's tool strip                                                                                     |
| `AddAssetType`            | How an asset type looks and is created in the asset browser. It merges with your C++ `[[ToastAsset]]` of the same type. |
| `AddToolbarItem`          | A control on every workspace toolbar                                                                                    |
| `AddSettingsPanel`        | A panel at the top of a project settings page                                                                           |
| `AddEditorAction`         | What an inspector action button declared by a node does                                                                 |
| `Export` / `OnTickThread` | Calling a C export of your native library, on the engine's thread                                                       |

### Opening it in an IDE

Open `editor/weather.editor.csproj` in Rider or Visual Studio. The project finds the editor SDK through `TOAST_EDITOR_SDK`, which the editor sets every time it starts (open it once before your IDE), or through a toast-editor build in a folder next to this repository. Once the SDK is found, **Run** starts the editor, which builds and loads your extension from source, and the Avalonia previewer works for `.axaml` files.

## Publishing

Push the repository and share the url. A project adds it from **Extensions** by url, optionally pinned to a tag (`https://github.com/you/toast-weather v1.0.0`), and other extensions list it the same way under `dependencies`.
