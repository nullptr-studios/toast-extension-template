/**
 * @file ExampleExtension.cs
 * @author Alexey
 * @brief The extension's editor extension entry point
 *
 * The editor creates the IEditorExtension it finds in this assembly and calls
 * Register() on the UI thread
 *
 * Everything added through the host belongs to the extension and is removed
 * when it unloads or hot-reloads, so there is nothing to undo by hand
 */

using editor.Extensions;

namespace editor.Example;

public sealed class ExampleExtension : IEditorExtension {
	/// Adds the extension's tools, asset types and other extension points
	/// Add them here, not later: the editor announces tools, toolbar items
	/// and settings panels once, right after this returns
	public void Register(IEditorHost host) {
		// // A dockable panel (drawer, side dock or its own window), a ToastTool subclass
		// host.AddToastTool(new MyTool());

		// // A tool in the viewport's tool strip, a ViewportTool subclass
		// host.AddTool(new MyViewportTool());

		// // How an asset type looks and is created in the asset browser, a BaseAsset subclass
		// // (editor.Assets.Types), merges with the engine's [[ToastAsset]] of the same type
		// host.AddAssetType(new MyAsset());

		// // A control on every workspace toolbar, the factory runs once per toolbar
		// host.AddToolbarItem("my-button", () => new Avalonia.Controls.Button { Content = "Hi" });

		// // A panel at the top of a project settings page (usually your settings group's name)
		// host.AddSettingsPanel("example", () => new MySettingsPanel());

		// // What an inspector action button declared by a node does
		// host.AddEditorAction("example.do_something", async node => { /* ... */ });

		// // Call a C export of your native library, look it up each time: a hot reload replaces the library
		// var hello = host.Export<HelloFn>("example_hello");
		// host.OnTickThread(() => hello?.Invoke());
	}

	// /// Undo anything Register() did outside the host: statics, event handlers, timers
	// public void Unregister() { }
}
