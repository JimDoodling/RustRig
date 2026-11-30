#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include "iron_sim.h"

using namespace godot;

static void initialize_ironroad(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(iron::IronSim);
}
static void uninitialize_ironroad(ModuleInitializationLevel level) {}

extern "C" GDExtensionBool GDE_EXPORT ironroad_library_init(GDExtensionInterfaceGetProcAddress get_proc, const GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
	GDExtensionBinding::InitObject obj(get_proc, lib, init);
	obj.register_initializer(initialize_ironroad);
	obj.register_terminator(uninitialize_ironroad);
	obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return obj.init();
}
