/**
 * @file example_extension.cpp
 * @author Your Name
 * @brief The extension's entry point
 *
 * The engine loads the library, creates one ExampleExtension through the
 * TOAST_EXTENSION line at the bottom, and calls its hooks at fixed points
 *
 * Every hook is optional: delete the ones you don't need, uncomment the ones
 * you do
 *
 * Most of what you register here (node types, asset types, settings groups,
 * Lua functions, layers, console commands) is tagged with this module and
 * removed automatically when the extension unloads
 *
 * That is what makes hot reload work, so prefer those APIs over globals that
 * outlive the library
 */

#include <toast/extensions/extension.hpp>
#include <toast/log.hpp>

namespace example {

class ExampleExtension : public toast::Extension {
public:
	/// Right after the library loads, no project or world exists yet
	/// Register things here: Lua functions, settings groups, services, layers, console commands
	void init(toast::ExtensionContext& /*ctx*/) override {
		TOAST_TRACE("ExampleExtension", "Hello Toast!");

		// // Lua: everything under ctx.lua() lands in a table named after your namespace (example.*)
		// auto lua = ctx.lua();
		// lua.function("add", [](i32 a, i32 b) { return a + b; });
		// lua.value("version", ctx.manifest().versionString());

		// // A layer that runs every frame without a node (needs <toast/application.hpp>)
		// ctx.pushLayer(std::make_unique<MyLayer>());

		// // A uri to a file in this extension's assets/ folder
		// const std::string logo = ctx.coreUri("textures/logo.png");
	}

	// /// A project is open and the world exists
	// void load(toast::ExtensionContext& ctx) override { }

	// /// The engine created its window, renderers create their surface here
	// /// Not called in the editor because it doesnt create one
	// void windowCreated(toast::ExtensionContext& ctx) override { }

	// /// Every frame, after events are dispatched and before nodes tick
	// void earlyTick(toast::ExtensionContext& ctx) override { }

	// /// Every frame, after all nodes ticked
	// void tick(toast::ExtensionContext& ctx) override { }

	// /// Once per fixed step, after the nodes fixedTick()
	// void fixedTick(toast::ExtensionContext& ctx) override { }

	// /// Before any extension is hot-reloaded, enabled or disabled, while the world is still alive
	// /// Drop pointers into nodes or types that may be about to go away
	// void beforeReload(toast::ExtensionContext& ctx) override { }

	// /// After the reload, once the world has been rebuilt
	// void afterReload(toast::ExtensionContext& ctx) override { }

	// /// The project closes, or this extension is unloaded while one is open
	// void unload(toast::ExtensionContext& ctx) override { }

	// /// Last call before the library is freed
	// /// Undo what init() did that the engine doesn't clean up for you
	// void destroy(toast::ExtensionContext& ctx) override { }
};

}

// Exports the class so the engine can create it, exactly one per extension
TOAST_EXTENSION(example::ExampleExtension)
