#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include "iron_sim.h"

using namespace godot;

static void initialize_rustrig(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(iron::IronSim);
}
static void uninitialize_rustrig(ModuleInitializationLevel level) {}

extern "C" GDExtensionBool GDE_EXPORT rustrig_library_init(GDExtensionInterfaceGetProcAddress get_proc, const GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
	GDExtensionBinding::InitObject obj(get_proc, lib, init);
	obj.register_initializer(initialize_rustrig);
	obj.register_terminator(uninitialize_rustrig);
	obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return obj.init();
}
