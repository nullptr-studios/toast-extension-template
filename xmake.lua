--[[
 * @file xmake.lua
 * @author Alexey
 * @brief Build file for the extension
 *
 * Toast Editor builds this for you when the extension is added to a project
 *
 * To build it yourself, set TOAST_SDK to an engine SDK folder and run
 * `xmake f -m releasedbg && xmake`
]]

set_project("toast-extension")
set_xmakever("3.0.0")
add_rules("mode.debug", "mode.releasedbg", "mode.release")

-- the engine's rules (toast.extension, toast.tests, toast.format) and helpers
includes(path.join(os.getenv("TOAST_SDK"), "xmake"))

-- Third-party packages, from xmake-repo (xmake.io/#/package/remote_package)
-- add_requires("stb")

target("extension", function ()
	-- Builds a shared library the engine can load: export macro
	-- (EXAMPLE_API), reflection code generation for [[ToastNode]] and friends,
	-- public headers mirrored to include/, and the install layout
	--
	-- It also runs clang-format on your sources before each build; to opt out, add
	--     set_values("toast.format", false)
	-- or set TOAST_NO_FORMAT=1 in your environment
	add_rules("toast.extension")
	add_files("src/**.cpp")

	-- add_packages("stb")

	-- Prebuilt DLLs to ship next to your library
	-- add_toast_bin_files("external/bin/*.dll")
end)

-- Unit tests
-- Put test files in tests/ and run `xmake run extension-tests`
-- add_toast_extensions() pulls in other extensions the tests need
-- target("extension-tests", function()
-- 	add_rules("toast.tests")
-- 	add_files("src/**.cpp", "tests/*.cpp")
-- 	-- add_toast_extensions("com.someone.input")
-- end)
